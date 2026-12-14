import { firestore } from "firebase-admin";
import { MailerSend, EmailParams, Sender, Recipient, APIResponse } from "mailer-send-ts";
import { type LegacyDocumentChange, type LegacyEventContext, logger } from "../../runtime/firebase";
import { kybJustSubmitted } from "../../kyb/submission";
import { mailIdentity } from "../../utils/mail_identity";
import { generateTemplateKybSubmittedEmail } from "../../template/email_kyb_submitted";
import { AppConfigRepository } from "../../database/app_config/app_config_repository";
import { EnvProvider } from "../../provider/env_provider";

/**
 * kyb/{uid} modifié → si le pro vient de soumettre (ou resoumettre après refus) son dossier (`kybStatus` passe à
 * PENDING), un e-mail part vers l'adresse de contact pour que l'équipe aille le valider dans le back-office.
 * Pas de retry : un échec d'envoi ne doit pas rejouer le passage en PENDING, déjà écrit par le pro.
 */
export default async (change: LegacyDocumentChange<firestore.DocumentSnapshot>, context: LegacyEventContext) => {
  const before = change.before.data();
  const after = change.after.data();
  if (!kybJustSubmitted(before, after)) return;
  const uid = context.params.uid;
  try {
    const config = await AppConfigRepository.instance.getMetadata();
    if (config?.mail === undefined) return;
    const sender = mailIdentity(config);
    const mailerSendConfig = EnvProvider.instance.mailerSendConfig;
    if (mailerSendConfig.apiKey == null) {
      throw new Error("No mailerSendConfig no apiKey found inside private key");
    }
    const mailersend = new MailerSend({ apiKey: mailerSendConfig.apiKey });

    const companyName = typeof after?.companyName === "string" ? after.companyName : "";
    const firstName = typeof after?.firstName === "string" ? after.firstName : "";
    const lastName = typeof after?.lastName === "string" ? after.lastName : "";
    const resubmission = before?.kybStatus === "REJECTED";
    const emailContent = generateTemplateKybSubmittedEmail(sender.appName, companyName, `${firstName} ${lastName}`.trim(), uid, resubmission);

    const emailParams: EmailParams = new EmailParams()
      .setFrom(new Sender(sender.fromEmail, sender.fromName))
      .setTo([new Recipient(sender.contactEmail, sender.appName)])
      .setReplyTo(new Sender(sender.replyToEmail, sender.replyToName))
      .setSubject(`${sender.appName} - ${resubmission ? "Dossier KYB renvoyé" : "Nouveau dossier KYB"} à valider`)
      .setHtml(emailContent)
      .setText("Dossier KYB à valider, merci de charger l'email au format HTML pour voir les détails.");
    const rep: APIResponse = await mailersend.email.send(emailParams);
    logger.info(rep);
  } catch (e) {
    logger.error("[Error] onSubmitKyb: ", e);
    throw e;
  }
};

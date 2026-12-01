/**
 * This is a part of the skeleton.
 * DO NOT MODIFY THIS FILE!
 */
import { firestore } from "firebase-admin";
import { mailIdentity } from "../../utils/mail_identity";
import { MailerSend, EmailParams, Sender, Recipient, APIResponse } from "mailer-send-ts";
import { EnvProvider } from "../../provider/env_provider";
import { generateTemplateReportEmail } from "../../template/email_report";
import { HttpsError, type LegacyEventContext, logger } from "../../runtime/firebase";

export default async (snap: firestore.QueryDocumentSnapshot<firestore.DocumentData>, context: LegacyEventContext) => {
  try {
    const reportData = snap.data()!;
    const config = (await firestore().collection("app_config").doc("metadata").get()).data();
    const type = reportData.type == "report" ? "signalement" : "annulation";
    const categories = reportData.categories?.join(", ");
    const baseUrl = config?.baseUrl;

    const object: firestore.DocumentReference | undefined | null = reportData.objectReported;
    const person: firestore.DocumentReference | undefined | null = reportData.fromId;
    const sendAt: firestore.Timestamp | undefined | null = reportData.sendAt;
    const formattedDate = sendAt?.toDate().toLocaleDateString("fr-FR");

    const emailContent = generateTemplateReportEmail(
      config?.appName,
      type,
      formattedDate ?? "",
      `${baseUrl ?? ""}~2Fusers~2F${person?.id ?? ""}`,
      person?.id ?? "",
      `${baseUrl ?? ""}${object?.path ?? ""}`,
      object?.id ?? "",
      `${baseUrl ?? ""}~2Freports~2F${snap.id}`,
      categories ?? "",
      reportData.files[0] ?? "",
      reportData.description ?? ""
    );
    const mailerSendConfig = EnvProvider.instance.mailerSendConfig;
    if (mailerSendConfig.apiKey == null) {
      throw new Error("No mailerSendConfig no apiKey found inside private key");
    }
    const mailersend = new MailerSend({ apiKey: mailerSendConfig.apiKey });

    if (config?.mail === undefined) return false;
    const sender = mailIdentity(config);
    const emailParams: EmailParams = new EmailParams()
      .setFrom(new Sender(sender.fromEmail, sender.fromName))
      .setTo([new Recipient(sender.contactEmail, sender.appName)])
      .setReplyTo(new Sender(sender.replyToEmail, sender.replyToName))
      .setSubject(`${sender.appName} - Nouveau signalement`)
      .setHtml(emailContent)
      .setText("Nouveau signalement, merci de charger l'email au format HTML pour voir les détails.");
    const rep: APIResponse = await mailersend.email.send(emailParams);
    logger.info(rep);
    return null;
  } catch (e: any) {
    logger.error("[Error] onCreateReport: ", e);
    throw new HttpsError("internal", e.message);
  }
};

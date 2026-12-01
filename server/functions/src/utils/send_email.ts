import { MailerSend, EmailParams, Sender, Recipient, APIResponse } from "mailer-send-ts";
import { mailIdentity } from "./mail_identity";
import { UserModel } from "../model/user/user_model";
import { AppMetadataConfig } from "../model/config/app_metadata_config";
import { EnvProvider } from "../provider/env_provider";

export async function sendEmail(config: AppMetadataConfig, userModel: UserModel, emailContent: string, emailSubject?: string): Promise<APIResponse> {
  const mailerSendConfig = EnvProvider.instance.mailerSendConfig;
  if (mailerSendConfig.apiKey == null) {
    throw new Error("No mailerSendConfig no apiKey found inside private key");
  }

  const mailersend = new MailerSend({
    apiKey: mailerSendConfig.apiKey,
  });

  const recipients = [new Recipient(userModel.email ?? "", userModel.fullName ?? "")];

  userModel.fullName.toUpperCase();

  const sender = mailIdentity(config);

  const emailParams: EmailParams = new EmailParams()
    .setFrom(new Sender(sender.fromEmail, sender.fromName))
    .setTo(recipients)
    .setReplyTo(new Sender(sender.replyToEmail, sender.replyToName))
    .setSubject(`${sender.appName} - ${emailSubject ?? "Nouveau signalement"}`)
    .setHtml(emailContent)
    .setText("Nouveau signalement, merci de charger l'email au format HTML pour voir les détails.");

  return mailersend.email.send(emailParams);
}

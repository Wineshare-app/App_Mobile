/**
 * This is a part of the skeleton.
 * DO NOT MODIFY THIS FILE!
 */
import * as express from "express";
import { mailIdentity } from "../../utils/mail_identity";
import * as cors from "cors";
import { type Response } from "express";
import { MailerSend, EmailParams, Sender, Recipient, APIResponse } from "mailer-send-ts";
import { EnvProvider, MailerSendConfig } from "../../provider/env_provider";
import { AppConfigRepository } from "../../database/app_config/app_config_repository";
import { AppMetadataConfig } from "../../model/config/app_metadata_config";
import { generateTemplateLandingPageEmail } from "../../template/email_landing_page";
import { logger, type Request } from "../../runtime/firebase";

const app = express();
app.use(cors({ origin: true }));

interface ContactEmailData {
  name: string;
  email: string;
  subject: string;
  message: string;
}

export default async (req: Request, res: Response): Promise<any> => {
  res.header("Access-Control-Allow-Origin", "*");
  res.header("Access-Control-Allow-Headers", "Origin, X-Requested-With, Content-Type, Accept,Authorization");
  res.status(200).send({ message: "Data received" });
  try {
    const data: ContactEmailData = req.body;
    const mailerSendConfig: MailerSendConfig = EnvProvider.instance.mailerSendConfig;
    const config: AppMetadataConfig | undefined = await AppConfigRepository.instance.getMetadata();

    if (mailerSendConfig.apiKey == undefined) {
      throw new Error("No mailerSendConfig no apiKey found inside private key");
    }
    if (data.email === undefined || data.email === null || data.email == "undefined") {
      throw new Error("No email found inside request");
    }
    if (config == undefined || config == null) {
      throw new Error("No config found inside database");
    }

    logger.warn(`${data.name} ${data.email} ${data.subject} ${data.message}`);
    logger.warn(`${req.body.name} ${req.body.email} ${req.body.subject} ${req.body.message}`);

    const sender = mailIdentity(config);
    const emailContent: string = generateTemplateLandingPageEmail(sender.appName, data.name, data.subject, data.email, data.message);

    const mailerSend: MailerSend = new MailerSend({
      apiKey: mailerSendConfig.apiKey ?? "",
    });

    const emailParams: EmailParams = new EmailParams()
      .setFrom(new Sender(sender.fromEmail, sender.fromName))
      .setTo([new Recipient(sender.contactEmail, sender.appName)])
      .setReplyTo(new Sender(sender.replyToEmail, sender.replyToName))
      .setSubject("Demande de renseignement")
      .setHtml(emailContent);

    const rep: APIResponse = await mailerSend.email.send(emailParams);
    logger.info(rep);
    return null;
  } catch (e) {
    logger.error("[Error] sendContactEmail: ", e);
    return { error: e };
  }
};

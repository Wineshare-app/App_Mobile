/**
 * This is a part of the skeleton.
 * DO NOT MODIFY THIS FILE!
 */
import { firestore } from "firebase-admin";
import { mailIdentity } from "../../utils/mail_identity";
import * as express from "express";
import * as cors from "cors";
import { type Response } from "express";
import { MailerSend, EmailParams, Sender, Recipient, APIResponse } from "mailer-send-ts";
import { EnvProvider, MailerSendConfig } from "../../provider/env_provider";
import { AppConfigRepository } from "../../database/app_config/app_config_repository";
import { AppMetadataConfig } from "../../model/config/app_metadata_config";
import { generateTemplateAccountDeletionEmail } from "../../template/email_delete_account";
import { logger, type Request } from "../../runtime/firebase";

const app = express();
app.use(cors({ origin: true }));

async function storeTokenInDatabase(email: string, token: string) {
  const db = firestore();
  const tokenExpiry = new Date(); // Obtenez la date et l'heure actuelles
  tokenExpiry.setHours(tokenExpiry.getHours() + 24); // Définir l'expiration pour 24 heures plus tard

  const tokenDocument = {
      email: email,
      token: token,
      expiresAt: tokenExpiry
  };

  try {
      await db.collection('accountDeletionRequests').doc(token).set(tokenDocument);
      console.log("Token stored successfully");
  } catch (error) {
      console.error("Error storing token: ", error);
      throw new Error("Error storing token in database");
  }
}

export default async (req: Request, res: Response): Promise<any> => {
  res.header("Access-Control-Allow-Origin", "*");
  res.header("Access-Control-Allow-Headers", "Origin, X-Requested-With, Content-Type, Accept,Authorization");
  res.status(200).send({ message: "Data received" });
  try {
    //const data: ContactEmailData = req.body;
    const email = req.body.email;
    const urlPath = req.body.urlPath;
    const mailerSendConfig: MailerSendConfig = EnvProvider.instance.mailerSendConfig;
    const config: AppMetadataConfig | undefined = await AppConfigRepository.instance.getMetadata();

    const token = require('crypto').randomBytes(48).toString('hex');
    
    if (mailerSendConfig.apiKey == undefined) {
      throw new Error("No mailerSendConfig no apiKey found inside private key");
    }
    if (email === undefined || email === null || email == "undefined") {
      throw new Error("No email found inside request");
    }
    if (config == undefined || config == null) {
      throw new Error("No config found inside database");
    }
    
    if (token === undefined || token === null || token == "undefined") { 
      throw new Error("No token found inside request");
    }

    await storeTokenInDatabase(email, token);

    const subject= "Demande de suppression de compte";

    let isDeleted:boolean = false;

    const userDeletedRef = firestore().collection('deleted_users');

    const snapshot = await userDeletedRef.where('email', '==', email).get();

    if (snapshot.empty) {
      logger.info("Aucun utilisateur n'a été trouvé avec l'adresse e-mail fournie");
      isDeleted = false;
    }
    else {
      isDeleted = true;
    }

    const emailContent: string = generateTemplateAccountDeletionEmail(email, urlPath, token, isDeleted);

    const mailerSend: MailerSend = new MailerSend({
      apiKey: mailerSendConfig.apiKey ?? "",
    });

    const sender = mailIdentity(config);
    const emailParams: EmailParams = new EmailParams()
      .setFrom(new Sender(sender.fromEmail, sender.fromName))
      .setTo([new Recipient(email, sender.appName)])
      .setReplyTo(new Sender(sender.replyToEmail, sender.replyToName))
      .setSubject(subject)
      .setHtml(emailContent);

    const rep: APIResponse = await mailerSend.email.send(emailParams);
    logger.info(rep);
    return null;
  } catch (e) {
    logger.error("[Error] onSendLandingPageMailDeleteAccount: ", e);
    return { error: e };
  }
};

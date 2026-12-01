/**
 * This is a part of the skeleton.
 * DO NOT MODIFY THIS FILE!
 */
import { auth, firestore } from "firebase-admin";
import { mailIdentity } from "../../utils/mail_identity";
import { UserProvider } from "../../provider/user_provider";
import { UserModelNullable } from "../../model/user/user_model";
import { sendEmail } from "../../utils/send_email";
import { AppMetadataConfig } from "../../model/config/app_metadata_config";
import { AppConfigRepository } from "../../database/app_config/app_config_repository";
import { generateTemplateResetPasswordEmail } from "../../template/email_reset_password";
import { logger } from "../../runtime/firebase";

interface SendResetPasswordData {
  email: string;
  displayName?: string;
}

export default async (data: SendResetPasswordData) => {
  try {
    const confirmLink = await auth().generatePasswordResetLink(data.email);
    const config: AppMetadataConfig | undefined = await AppConfigRepository.instance.getMetadata();

    logger.info(`reset Password link sent to: ${data.email} with link: ${confirmLink}`);
    if (config == null || config == undefined) {
      logger.error("[Error] sendEmailVerification: config is null or undefined");
      return false;
    }
    const userQuery: firestore.QuerySnapshot<UserModelNullable> = await UserProvider.instance.getUserByEmail(data.email);

    if (userQuery == null || userQuery == undefined || userQuery.docs.length == 0) {
      logger.error("[Error] sendResetPassword: userQuery is null or undefined");
      return false;
    }

    const user: UserModelNullable = userQuery.docs[0].data();

    if (user == null || user == undefined) {
      logger.error("[Error] sendResetPassword: user is null or undefined");
      return false;
    }

    const sender = mailIdentity(config);
    const emailContent = generateTemplateResetPasswordEmail(user.firstname ?? user.pseudo ?? sender.appName, confirmLink, sender.contactEmail);

    await sendEmail(config, user, emailContent, "Réinitialisation de mot de passe");
    return true;
  } catch (e) {
    logger.error("[Error] sendResetPassword: ", e);
    return { error: e };
  }
};

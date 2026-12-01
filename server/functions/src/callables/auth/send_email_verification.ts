/**
 * This is a part of the skeleton.
 * DO NOT MODIFY THIS FILE!
 */
import { auth, firestore } from "firebase-admin";
import { mailIdentity } from "../../utils/mail_identity";
import { UserRecord } from "firebase-admin/auth";
import { generateTemplateVerifyYourEmail } from "../../template/email_verify_your_account";
import { sendEmail } from "../../utils/send_email";
import { UserProvider } from "../../provider/user_provider";
import { UserModelNullable } from "../../model/user/user_model";
import { TimestampNullable } from "../../utils/type";
import { AppConfigRepository } from "../../database/app_config/app_config_repository";
import { AppMetadataConfig } from "../../model/config/app_metadata_config";
import { UserSecurityMetadataModel } from "../../model/user/metadata/user_security_metadata_model";
import { logger } from "../../runtime/firebase";

export default async (data: any) => {
  try {
    const { uid } = data;
    const userRecord: UserRecord = await auth().getUser(uid);

    if (userRecord.emailVerified) {
      return false;
    }

    const user: UserModelNullable = await UserProvider.instance.getUser(uid);
    const userSecurity: UserSecurityMetadataModel | undefined = await UserProvider.instance.securityRepository.getDocument(uid);

    if (userSecurity == null || userSecurity == undefined) {
      logger.error("[Error] sendEmailVerification: userSecurity is null or undefined");
      return false;
    }
    if (user == null || user == undefined) {
      logger.error("[Error] sendEmailVerification: user is null or undefined");
      return false;
    }

    const lastVerifEmailAt: TimestampNullable = userSecurity.lastVerifEmailAt;

    if (lastVerifEmailAt != null && lastVerifEmailAt != undefined) {
      const now: Date = new Date();
      const diff: number = now.getTime() - lastVerifEmailAt.toDate().getTime();
      const diffHours: number = diff / (1000 * 3600);
      if (diffHours < 6) {
        return false;
      }
    }

    await UserProvider.instance.securityRepository.updateField(uid, "lastVerifEmailAt", firestore.FieldValue.serverTimestamp());

    const confirmLink = await auth().generateEmailVerificationLink(user.email!);
    const config: AppMetadataConfig | undefined = await AppConfigRepository.instance.getMetadata();

    if (config == null || config == undefined) {
      logger.error("[Error] sendEmailVerification: config is null or undefined");
      return false;
    }
    const sender = mailIdentity(config);
    const emailContent = generateTemplateVerifyYourEmail(sender.appName, confirmLink, sender.contactEmail);
    await sendEmail(config, user, emailContent, "Email de vérification");

    return true;
  } catch (e) {
    logger.error("[Error] sendEmailVerification: ", e);
    return { error: e };
  }
};

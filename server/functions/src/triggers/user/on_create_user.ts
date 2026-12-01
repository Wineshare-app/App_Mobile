import { firestore } from "firebase-admin";
import { mailIdentity } from "../../utils/mail_identity";
import { UserModel } from "../../model/user/user_model";
import { sendEmail } from "../../utils/send_email";
import { generateTemplateWelcomeEmail } from "../../template/email_welcome";
import { AppConfigRepository } from "../../database/app_config/app_config_repository";
import { AppMetadataConfig } from "../../model/config/app_metadata_config";
import { HttpsError, type LegacyEventContext, logger } from "../../runtime/firebase";

export default async (snap: firestore.QueryDocumentSnapshot<firestore.DocumentData>, context: LegacyEventContext) => {
  try {
    const id: string = context.params.userId;
    const userModel: UserModel = UserModel.fromFirestore(snap);

    logger.info(`[Info] onCreateUser : ${id}`); // identifiant seul : le modèle complet (e-mail, nom, téléphone) n'a pas à finir dans les journaux

    /** Skeleton Do not modify */
    await sendWelcomeEmail(id, userModel);
    /** Ending */
  } catch (e: any) {
    logger.error("[Error] onCreateReport: ", e);
    throw new HttpsError("internal", e.message);
  }
};

/** Do not modify this function */
async function sendWelcomeEmail(id: string, userModel: UserModel): Promise<void> {
  const config: AppMetadataConfig | undefined = await AppConfigRepository.instance.getMetadata();

  if (config == null || config == undefined) {
    return Promise.reject("AppConfig is null or undefined");
  }
  const sender = mailIdentity(config);
  const emailContent = generateTemplateWelcomeEmail(sender.appName, sender.contactEmail);

  await sendEmail(config, userModel, emailContent, "Bienvenue"); // sendEmail préfixe déjà le nom de l'app
  return Promise.resolve();
}

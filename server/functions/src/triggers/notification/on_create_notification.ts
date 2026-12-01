/**
 * This is a part of the skeleton.
 * DO NOT MODIFY THIS FILE!
 */
import { firestore, messaging } from "firebase-admin";
import { NotificationModel } from "../../model/notification/notification_model";
import { UserProvider } from "../../provider/user_provider";
import { UserMetadataModel } from "../../model/user/metadata/user_metadata_model";
import { type LegacyEventContext, logger } from "../../runtime/firebase";

export default async (snap: firestore.QueryDocumentSnapshot, context: LegacyEventContext) => {
  try {
    const notificationModel: NotificationModel = NotificationModel.fromFirestore(snap);

    const payload = {
      notification: {
        title: notificationModel.title ?? "",
        body: notificationModel.body ?? "",
      },
      data: {
        type: notificationModel.type ?? "",
        metadata: JSON.stringify(notificationModel.metadata ?? {}),
      },
    };

    if (notificationModel.toTopic == true && notificationModel.topic != null && notificationModel.topic != "") {
      await messaging().send({
        topic: notificationModel.topic,
        ...payload,
      });
    } else {
      const tokens: string[] = [];
      for (const userId of notificationModel.sendToIds) {
        const user: UserMetadataModel | undefined = await UserProvider.instance.metadataRepository.getDocument(userId);

        if (user == undefined || user == null) {
          logger.warn(`User ${userId} doesn't have a valide UserMetadataModel`);
          continue;
        }

        if (!user.fcmToken) continue;
        tokens.push(user.fcmToken);
      }

      if (tokens.length > 0) {
        logger.warn(`Sending notifications to : ${tokens.length}`);
        for (const token of tokens) {
          try {
            await messaging().send({
              token,
              ...payload,
            });
          } catch (error) {
            logger.error(`Error while sending notification to token ${token}`, error);
          }
        }
      } else {
        logger.warn(`Can't send notification because all user assign don't have a token`);
      }
    }

    await snap.ref.update({
      sendingStatus: "success",
    });
    return { code: 200, message: "success" };
  } catch (e) {
    logger.error("[Error] sendPushNotification: ", e);
    await snap.ref.update({
      sendingStatus: "error",
    });
    return { error: e };
  }
};

/**
 * This is a part of the skeleton.
 * DO NOT MODIFY THIS FILE!
 */
import { auth } from "firebase-admin";
import { UserRecord } from "firebase-admin/auth";
import { logger } from "../../runtime/firebase";

interface SendEmailVerificationData {
  uid: string;
  newEmail: string;
}

export default async (data: SendEmailVerificationData) => {
  try {
    const user: UserRecord = await auth().getUser(data.uid);

    if (user.emailVerified) {
      return false;
    }
    const confirmLink = await auth().generateVerifyAndChangeEmailLink(user.email!, data.newEmail);

    logger.info(`Email verification link sent to: ${user.email} with link: ${confirmLink}`);

    return true;
  } catch (e) {
    logger.error("[Error] sendEmailVerification: ", e);
    return { error: e };
  }
};

/**
 * This is a part of the skeleton.
 * DO NOT MODIFY THIS FILE!
 */
import { auth } from "firebase-admin";
import { logger } from "../../runtime/firebase";

interface ChangeEmailData {
  email: string;
  newEmail: string;
}

export default async (data: ChangeEmailData) => {
  try {
    const res = await auth().getUserByEmail(data.email);

    if (res != null) {
      await auth().updateUser(res.uid, { email: data.newEmail });
      return true;
    }
    return false;
  } catch (e) {
    logger.error("[Error] changeEmail: ", e);
    return { error: e };
  }
};

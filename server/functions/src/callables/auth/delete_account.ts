/**
 * This is a part of the skeleton.
 * DO NOT MODIFY THIS FILE!
 */
import { auth, firestore, storage } from "firebase-admin";
import { DeletedUserRepositoryRepository } from "../../database/deleted_users/deleted_user_repository";
import { UserRecord } from "firebase-admin/auth";
import { logger } from "../../runtime/firebase";

interface DeleteAccountData {
  uid: string;
}

export default async (data: DeleteAccountData) => {
  try {
    const ref = firestore().collection("users").doc(data.uid);
    const user: UserRecord = await auth().getUser(data.uid);
    firestore().recursiveDelete(ref);
    await DeletedUserRepositoryRepository.instance.addFromUserRecord(user);
    await auth().deleteUser(data.uid);
    await firestore().recursiveDelete(ref);
    await storage().bucket().deleteFiles({
      prefix: `users/${data.uid}`
    });
    return true;
  } catch (e) {
    logger.error("[Error] deleteAccount: ", e);
    return { error: e };
  }
};

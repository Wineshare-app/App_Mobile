/**
 * This is a part of the skeleton.
 * DO NOT MODIFY THIS FILE!
 */
import { auth } from "firebase-admin";
import { logger } from "../../runtime/firebase";

interface EmailIsAlreadyUsedData {
  email: string;
}

export default async (data: EmailIsAlreadyUsedData) => {
  try {
    return (await auth().getUserByEmail(data.email)) != null;
  } catch (e) {
    logger.error("[Error] emailIsAlreadyUsed: ", e);
    return { error: e };
  }
};

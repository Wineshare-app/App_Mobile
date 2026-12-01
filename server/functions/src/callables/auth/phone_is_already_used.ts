/**
 * This is a part of the skeleton.
 * DO NOT MODIFY THIS FILE!
 */
import { auth } from "firebase-admin";
import { logger } from "../../runtime/firebase";

interface PhoneIsAlreadyUsedData {
  phone: string;
}

export default async (data: PhoneIsAlreadyUsedData) => {
  try {
    return (await auth().getUserByPhoneNumber(data.phone)) != null;
  } catch (e) {
    logger.error("[Error] phoneIsAlreadyUsed: ", e);
    return { error: e };
  }
};

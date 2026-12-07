/**
 * This is a part of the skeleton.
 * DO NOT MODIFY THIS FILE!
 */
import { cancelStripeSubscriptions } from "../../billing/gateway";
import { auth, firestore } from "firebase-admin";
import { DeletedUserRepositoryRepository } from "../../database/deleted_users/deleted_user_repository";
import { UserRecord } from "firebase-admin/auth";
import * as express from "express";
import * as cors from "cors";
import { type Response } from "express";
import { logger, type Request } from "../../runtime/firebase";

const app = express();
app.use(cors({ origin: true }));

export default async (req: Request, res: Response): Promise<any> => {
  res.header("Access-Control-Allow-Origin", "*");
  res.header("Access-Control-Allow-Headers", "Origin, X-Requested-With, Content-Type, Accept,Authorization");
  res.status(200).send({ message: "Data received" });
  try {
    const token = req.body.token;

    logger.info("url: ", req);

    logger.info("query: ", req.query);

    logger.info("token: ", token);

    if (token === undefined || token === null || token == "undefined") {
      throw new Error("No token provided");
    }

    if (typeof token !== 'string') {
      res.status(400).send({ message: "Invalid token format" });
      return;
    }

    const db = firestore();
    const tokenDoc = await db.collection('accountDeletionRequests').doc(token).get();

    if (!tokenDoc.exists) {
      throw new Error("Invalid or expired token");
    }

    const tokenData = tokenDoc.data();
    if (new Date() > tokenData?.expiresAt.toDate()) {
      throw new Error("Token has expired");
    }

    const userEmail = tokenData?.email;
    const user: UserRecord = await auth().getUserByEmail(userEmail);

    logger.info("user ID: ", user.uid);
    logger.info("user Mail: ", user.uid);

    await DeletedUserRepositoryRepository.instance.addFromUserRecord(user);
    // Ce chemin ne supprime pas users/{uid} (donc pas de déclencheur) : la résiliation Stripe se fait ici, avant le compte.
    await cancelStripeSubscriptions(user.uid);
    await auth().deleteUser(user.uid);

    await db.collection('accountDeletionRequests').doc(token).delete();

    res.status(200).send({ message: "User deleted successfully" });
    return true;
  } catch (e) {
    logger.error("[Error] deleteAccountByEmail: ", e);
    return { error: e };
  }
};

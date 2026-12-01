/**
 * This is a part of the skeleton.
 * DO NOT MODIFY THIS FILE!
 */
import { firestore } from "firebase-admin";

class NotificationModel {
  sendToIds: string[];
  title: string;
  body?: string;
  type?: string;
  toTopic: boolean;
  topic?: string;
  metadata: { [key: string]: any };

  constructor() {
    this.sendToIds = [];
    this.title = "";
    this.body = "";
    this.type = "";
    this.toTopic = false;
    this.topic = "";
    this.metadata = {};
  }

  static fromJson(json: Map<string, any>): NotificationModel {
    return Object.assign(new NotificationModel(), json);
  }

  static fromFirestore(snapshot: firestore.DocumentSnapshot<firestore.DocumentData>): NotificationModel {
    if (!snapshot.exists) throw new Error("Document does not exist");
    if (!snapshot.data()) throw new Error("Document data is empty");

    return Object.assign(new NotificationModel(), snapshot.data());
  }

  static toFirestore(data: Partial<NotificationModel>): firestore.DocumentData {
    return data;
  }
}

const NotificationModelConverter: firestore.FirestoreDataConverter<NotificationModel> = {
  toFirestore: NotificationModel.toFirestore as any,
  fromFirestore: NotificationModel.fromFirestore,
};

export { NotificationModel, NotificationModelConverter };

import * as admin from "firebase-admin";
import { setGlobalOptions } from "firebase-functions/v2";

admin.initializeApp();
setGlobalOptions({
  region: "europe-west9",
  serviceAccount: "wineshare-448aa@appspot.gserviceaccount.com",
});

export * from "./callables/index";
export * from "./https_requests/index";
export * from "./triggers/index";

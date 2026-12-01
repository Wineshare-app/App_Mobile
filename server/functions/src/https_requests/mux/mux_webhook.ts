import { MUX_WEBHOOK_SECRET, readSecret } from "../../config/secrets";
import { editMedia } from "../../mux/store";
import { webhookHandler } from "../../mux/webhook";

/** Webhook Mux : branche le secret de signature et l'écriture Firestore sur le gestionnaire testé. */
export default webhookHandler({ secret: () => readSecret(MUX_WEBHOOK_SECRET), edit: editMedia, now: Date.now });

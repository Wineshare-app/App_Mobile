import { MUX_TOKEN_ID, MUX_TOKEN_SECRET, readSecret } from "../../config/secrets";
import { createAsset } from "../../mux/client";
import { ingestHandler } from "../../mux/ingest";
import { bucketName, editMedia } from "../../mux/store";

/** posts/{postId} créé → asset Mux (vidéo Storage du post) : branche les secrets, le bucket et l'écriture Firestore sur le gestionnaire testé. */
export default ingestHandler({
  bucket: bucketName,
  edit: editMedia,
  createAsset: (url, postId) => createAsset({ tokenId: readSecret(MUX_TOKEN_ID), tokenSecret: readSecret(MUX_TOKEN_SECRET), url, postId }),
});

import { getDownloadURL, ref, uploadBytes } from "firebase/storage";
import { storage } from "@/lib/firebase/client";

/** Envoie un fichier à `path` et renvoie son URL de téléchargement (`storeUrl: true` de l'ancien CMS). */
export async function uploadImage(path: string, file: File): Promise<string> {
  const storageRef = ref(storage(), path);
  await uploadBytes(storageRef, file, { contentType: file.type });
  return getDownloadURL(storageRef);
}

import { AppMetadataConfig } from "../model/config/app_metadata_config";

/** Nom de l'app quand `app_config/metadata.appName` est absent. */
const DEFAULT_APP_NAME = "WineShare";

export interface MailIdentity {
  appName: string;
  fromEmail: string;
  fromName: string;
  replyToEmail: string;
  replyToName: string;
  /** Destinataire des messages adressés à l'équipe (formulaire de contact, signalements). */
  contactEmail: string;
}

const clean = (value: unknown): string | undefined =>
  typeof value === "string" && value.trim() !== "" ? value.trim() : undefined;

/**
 * Identité des e-mails envoyés par les fonctions, lue dans `app_config/metadata` (`appName`, `contactEmail`,
 * `mail.from`, `mail.fromName`, `mail.replyTo`). Les replis restent dans cette configuration ; sans aucune adresse
 * configurée, l'envoi s'arrête sur une erreur explicite.
 */
export function mailIdentity(config: AppMetadataConfig | undefined): MailIdentity {
  const appName = clean(config?.appName) ?? DEFAULT_APP_NAME;
  const fromEmail = clean(config?.mail?.from) ?? clean(config?.contactEmail);
  if (!fromEmail) {
    throw new Error("Adresse d'envoi des e-mails absente : renseigner app_config/metadata.mail.from.");
  }
  const replyToEmail = clean(config?.mail?.replyTo) ?? fromEmail;
  return {
    appName,
    fromEmail,
    fromName: clean(config?.mail?.fromName) ?? appName,
    replyToEmail,
    replyToName: appName,
    contactEmail: clean(config?.contactEmail) ?? replyToEmail,
  };
}

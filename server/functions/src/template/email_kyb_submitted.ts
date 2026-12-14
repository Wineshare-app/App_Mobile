import { wrapEmailLayout, EMAIL_H1_STYLE, EMAIL_P_STYLE, EMAIL_HR } from "./_email_layout";

/** Raison sociale et contact viennent de la saisie du professionnel : jamais insérés tels quels dans le HTML. */
const esc = (value: string): string => value.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;").replace(/'/g, "&#39;");

/**
 * E-mail à l'adresse de contact quand un professionnel soumet (ou resoumet après refus) son dossier KYB : à
 * examiner dans le back-office.
 */
export function generateTemplateKybSubmittedEmail(appName: string, companyName: string, contactName: string, uid: string, resubmission: boolean, logoUrl: string = ""): string {
  const title = resubmission ? "Dossier KYB renvoy&#233;" : "Nouveau dossier KYB";
  const verb = resubmission ? "renvoy&#233;" : "soumis";
  const content = `
    <h1 class="h3" style="${EMAIL_H1_STYLE}" align="left">${title} &#224; valider</h1>
    <br>
    ${EMAIL_HR}
    <br>
    <p class="text-gray-700" style="${EMAIL_P_STYLE}" align="left">Un professionnel vient d'avoir ${verb} son dossier KYB sur ${esc(appName)} :</p>
    <br>
    <ul>
      <li class="text-gray-600" style="color: #718096;">Raison sociale : ${esc(companyName) || "&#8212;"}</li>
      <li class="text-gray-600" style="color: #718096;">Contact : ${esc(contactName) || "&#8212;"}</li>
      <li class="text-gray-600" style="color: #718096;">Identifiant du dossier (uid) : ${esc(uid)}</li>
    </ul>
    <p class="text-gray-700" style="${EMAIL_P_STYLE}" align="left">Rendez-vous dans le back-office, rubrique « Dossiers KYB », pour l'examiner.</p>
    ${EMAIL_HR}
  `;
  return wrapEmailLayout(logoUrl, content);
}

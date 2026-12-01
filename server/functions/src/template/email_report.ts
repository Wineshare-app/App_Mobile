/**
 * This is a part of the skeleton.
 * DO NOT MODIFY THIS FILE!
 */
import { wrapEmailLayout, EMAIL_H1_STYLE, EMAIL_P_STYLE, EMAIL_LINK_STYLE, EMAIL_HR } from "./_email_layout";

export function generateTemplateReportEmail(
  appName: string,
  type: string,
  date: string,
  idPersonUrl: string,
  idPerson: string,
  idObjectUrl: string,
  idObject: string,
  repordIdUrl: string,
  categories: string,
  storageRepoUrl: string,
  description: string,
  logoUrl: string = ""
): string {
  const content = `
    <h1 class="h3" style="${EMAIL_H1_STYLE}" align="left">${type} ${appName}</h1>
    <br>
    ${EMAIL_HR}
    <br>
    <p class="text-gray-700" style="${EMAIL_P_STYLE}" align="left">Nouveau ${type} r&#233;alis&#233; &#224; la date du ${date} :</p>
    <br>
    <ul>
      <li class="text-gray-600" style="color: #718096;">Id de la personne qui signale : <a href="${idPersonUrl}" style="${EMAIL_LINK_STYLE}">${idPerson}</a></li>
      <li class="text-gray-600" style="color: #718096;">Id de l'objet ou la personne signal&#233; : <a href="${idObjectUrl}" style="${EMAIL_LINK_STYLE}">${idObject}</a></li>
      <li class="text-gray-600" style="color: #718096;">Contenu du signalement : <a href="${repordIdUrl}" style="${EMAIL_LINK_STYLE}">${categories}</a></li>
      <li class="text-gray-600" style="color: #718096;">Description du signalement : <a href="${repordIdUrl}" style="${EMAIL_LINK_STYLE}">${description}</a></li>
      <li class="text-gray-600" style="color: #718096;">Fichiers du signalement : <a href="${storageRepoUrl}" style="${EMAIL_LINK_STYLE}">Voir les fichiers</a></li>
    </ul>
    ${EMAIL_HR}
  `;
  return wrapEmailLayout(logoUrl, content);
}

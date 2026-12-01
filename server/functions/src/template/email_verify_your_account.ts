/**
 * This is a part of the skeleton.
 * DO NOT MODIFY THIS FILE!
 */
import { wrapEmailLayout, EMAIL_H1_STYLE, EMAIL_P_STYLE, EMAIL_SUPPORT_P_STYLE, EMAIL_LINK_STYLE } from "./_email_layout";

export function generateTemplateVerifyYourEmail(appName: string, verifLink: string, contactEmail: string, logoUrl: string = ""): string {
  const content = `
    <h1 class="h3" style="${EMAIL_H1_STYLE}">V&#233;rifier votre compte</h1>
    <br>
    <p class="text-gray-700" style="${EMAIL_P_STYLE}" align="left">Afin de continuer sur l'application ${appName}, merci de confirmer votre adresse e-mail avec le lien ci-dessous :</p>
    <br>
    <a href="${verifLink}" style="${EMAIL_LINK_STYLE}">Confirmer votre adresse email</a>
    <br><br>
    <p style="${EMAIL_SUPPORT_P_STYLE}" class="text-gray-600" align="left">Besoin d'aide ? <a class="text-blue-500" href="mailto:${contactEmail}" style="${EMAIL_LINK_STYLE}">Contacter le support</a></p>
  `;
  return wrapEmailLayout(logoUrl, content);
}

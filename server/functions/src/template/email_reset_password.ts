/**
 * This is a part of the skeleton.
 * DO NOT MODIFY THIS FILE!
 */
import { wrapEmailLayout, EMAIL_H1_STYLE, EMAIL_P_STYLE, EMAIL_SUPPORT_P_STYLE, EMAIL_LINK_STYLE } from "./_email_layout";

export function generateTemplateResetPasswordEmail(fullname: string, verifLink: string, contactEmail: string, logoUrl: string = "", appName: string = ""): string {
  const title = appName ? `R&#233;initialisation du mot de passe ${appName}` : `Bonjour ${fullname}`;
  const content = `
    <h1 class="h3" style="${EMAIL_H1_STYLE}" align="left">${title}</h1>
    <br>
    <p class="text-gray-700" style="${EMAIL_P_STYLE}" align="left">Vous avez fait la demande de r&#233;initialisation de mot de passe. Cliquez sur le lien ci-dessous pour d&#233;finir votre nouveau mot de passe.</p>
    <br>
    <a href="${verifLink}" style="${EMAIL_LINK_STYLE}">Changer mon mot de passe</a>
    <p class="text-gray-700" style="${EMAIL_P_STYLE}" align="left"><br>Si vous n'&#234;tes pas &#224; l'origine de cette demande, merci d'ignorer ce message.</p>
    <br>
    <p style="${EMAIL_SUPPORT_P_STYLE}" class="text-gray-600" align="left">Besoin d'aide ? <a class="text-blue-500" href="mailto:${contactEmail}" style="${EMAIL_LINK_STYLE}">Contacter le support</a></p>
  `;
  return wrapEmailLayout(logoUrl, content);
}

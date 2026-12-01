/**
 * This is a part of the skeleton.
 * DO NOT MODIFY THIS FILE!
 */
import { wrapEmailLayout, EMAIL_H1_STYLE, EMAIL_P_STYLE, EMAIL_LINK_STYLE } from "./_email_layout";

export function generateTemplateWelcomeEmail(appName: string, contactEmail: string, logoUrl: string = ""): string {
  const content = `
    <h1 class="h3" style="${EMAIL_H1_STYLE}" align="left">Bienvenue sur ${appName}</h1>
    <br>
    <p class="text-gray-700" style="${EMAIL_P_STYLE}" align="left">
      Nous sommes ravis que vous ayez d&#233;cid&#233; de nous rejoindre.<br><br>
      En vous connectant, vous pourrez acc&#233;der &#224; l'ensemble des fonctionnalit&#233;s que notre application a &#224; vous offrir et esp&#233;rons que vous les appr&#233;cierez.<br><br>
      Enfin, nous vous invitons &#224; nous <a class="text-blue-400" href="mailto:${contactEmail}" style="${EMAIL_LINK_STYLE}">contacter</a> en cas de questions ou de commentaires &#224; nous faire parvenir et vous disons &#224; tr&#232;s bient&#244;t.<br><br>
      Votre &#233;quipe ${appName}
    </p>
  `;
  return wrapEmailLayout(logoUrl, content);
}

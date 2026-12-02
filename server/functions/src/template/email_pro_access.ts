import { wrapEmailLayout, EMAIL_H1_STYLE, EMAIL_P_STYLE, EMAIL_SUPPORT_P_STYLE, EMAIL_LINK_STYLE } from "./_email_layout";

/** Le nom de la fiche et l'adresse viennent de saisies d'administrateur : jamais insérés tels quels dans le HTML. */
const esc = (value: string): string => value.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;").replace(/'/g, "&#39;");

/**
 * E-mail d'accès d'un professionnel dont le compte vient d'être créé par le back-office : son adresse de connexion, le lien pour choisir
 * son mot de passe et la marche à suivre dans l'app. Un lien Firebase expire au bout d'une heure : l'e-mail indique donc le « Mot de
 * passe oublié » de l'app comme filet de sécurité, le compte existant déjà.
 */
export function generateTemplateProAccessEmail(establishmentName: string, email: string, passwordLink: string, contactEmail: string, appName: string, logoUrl: string = ""): string {
  const content = `
    <h1 class="h3" style="${EMAIL_H1_STYLE}" align="left">Votre acc&#232;s &#224; ${esc(appName)}</h1>
    <br>
    <p class="text-gray-700" style="${EMAIL_P_STYLE}" align="left">Un compte professionnel vient d'&#234;tre cr&#233;&#233; pour <strong>${esc(establishmentName)}</strong>.<br>Votre identifiant de connexion est votre adresse e-mail : <strong>${esc(email)}</strong>.</p>
    <br>
    <p class="text-gray-700" style="${EMAIL_P_STYLE}" align="left">Commencez par choisir votre mot de passe :</p>
    <br>
    <a href="${esc(passwordLink)}" style="${EMAIL_LINK_STYLE}">Choisir mon mot de passe</a>
    <p class="text-gray-700" style="${EMAIL_P_STYLE}" align="left"><br>Ouvrez ensuite l'application ${esc(appName)} et touchez &#171;&#160;Connexion&#160;&#187; (et non &#171;&#160;Cr&#233;er un compte&#160;&#187;). &#192; votre premi&#232;re connexion, acceptez les conditions puis validez votre num&#233;ro de mobile par SMS.</p>
    <p class="text-gray-700" style="${EMAIL_P_STYLE}" align="left"><br>Le lien est valable une heure. S'il a expir&#233;, ouvrez l'application, touchez &#171;&#160;Connexion&#160;&#187; puis &#171;&#160;Mot de passe oubli&#233;&#160;&#187; et saisissez cette adresse : vous recevrez un nouveau lien.</p>
    <br>
    <p style="${EMAIL_SUPPORT_P_STYLE}" class="text-gray-600" align="left">Besoin d'aide ? <a class="text-blue-500" href="mailto:${esc(contactEmail)}" style="${EMAIL_LINK_STYLE}">Contacter le support</a></p>
  `;
  return wrapEmailLayout(logoUrl, content);
}

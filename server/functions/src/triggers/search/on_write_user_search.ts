import { searchHandler } from "./search_handler";

/** users/{id} écrit → index `wineshare_users` (seulement les comptes `userType == "client"`, prénom/nom/pseudo/miniature). */
export default searchHandler("users", "onWriteUserSearch");

import { searchHandler } from "./search_handler";

/** establishments/{id} écrit → index `wineshare_establishments` (seulement les fiches `visible == true`). */
export default searchHandler("establishments", "onWriteEstablishmentSearch");

import { searchHandler } from "./search_handler";

/** wines/{id} écrit → index `wineshare_wines`. */
export default searchHandler("wines", "onWriteWineSearch");

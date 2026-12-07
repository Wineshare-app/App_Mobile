import { ChevronLeft, ChevronRight } from "lucide-react";
import { Button } from "@/components/ui/Button";

/** Pagination simple (curseurs Firestore) : pas de compte total, seulement « précédent » / « suivant ». */
export function Pager({ pageIndex, hasNextPage, hasPrevPage, onPrev, onNext }: { pageIndex: number; hasNextPage: boolean; hasPrevPage: boolean; onPrev: () => void; onNext: () => void }) {
  if (pageIndex === 0 && !hasNextPage) return null;
  return (
    <div className="flex items-center justify-between">
      <span className="text-sm text-text-secondary">Page {pageIndex + 1}</span>
      <div className="flex gap-2">
        <Button variant="secondary" size="sm" disabled={!hasPrevPage} onClick={onPrev}><ChevronLeft className="size-4" /> Précédent</Button>
        <Button variant="secondary" size="sm" disabled={!hasNextPage} onClick={onNext}>Suivant <ChevronRight className="size-4" /></Button>
      </div>
    </div>
  );
}

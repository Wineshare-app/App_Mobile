import type { ReactNode } from "react";

export interface Column<T> {
  key: string;
  header: string;
  render: (row: T) => ReactNode;
  className?: string;
}

export interface Selection {
  selected: Set<string>;
  onToggle: (id: string) => void;
  onToggleAll: () => void;
}

/** Table générique : une ligne par document, colonnes décrites par l'appelant. `onRowClick` ouvre la fiche, `selection` ajoute des cases à cocher. */
export function Table<T extends { id: string }>({ columns, rows, onRowClick, selection }: { columns: Column<T>[]; rows: T[]; onRowClick?: (row: T) => void; selection?: Selection }) {
  const allSelected = selection !== undefined && rows.length > 0 && rows.every((r) => selection.selected.has(r.id));

  return (
    <div className="overflow-x-auto rounded-card border border-border bg-surface">
      <table className="w-full text-left text-sm">
        <thead>
          <tr className="border-b border-border bg-surface-muted text-xs font-semibold uppercase tracking-wide text-text-secondary">
            {selection && (
              <th className="w-10 px-4 py-3">
                <input type="checkbox" checked={allSelected} onChange={selection.onToggleAll} className="size-4 rounded border-border text-primary focus:ring-primary" />
              </th>
            )}
            {columns.map((col) => (
              <th key={col.key} className={col.className ?? "px-4 py-3"}>{col.header}</th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rows.map((row) => (
            <tr
              key={row.id}
              onClick={() => onRowClick?.(row)}
              className={onRowClick ? "cursor-pointer border-b border-border last:border-0 hover:bg-surface-muted" : "border-b border-border last:border-0"}
            >
              {selection && (
                <td className="px-4 py-3" onClick={(e) => e.stopPropagation()}>
                  <input type="checkbox" checked={selection.selected.has(row.id)} onChange={() => selection.onToggle(row.id)} className="size-4 rounded border-border text-primary focus:ring-primary" />
                </td>
              )}
              {columns.map((col) => (
                <td key={col.key} className={col.className ?? "px-4 py-3"}>{col.render(row)}</td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

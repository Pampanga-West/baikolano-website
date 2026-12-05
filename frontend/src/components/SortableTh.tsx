import type { SortDirection } from "../lib/useTableSort"

export default function SortableTh<K extends string>({
  label,
  sortKey,
  activeKey,
  sortDir,
  defaultDir = "asc",
  onSort,
}: {
  label: string
  sortKey: K
  activeKey: K | null
  sortDir: SortDirection
  defaultDir?: SortDirection
  onSort: (key: K, defaultDir?: SortDirection) => void
}) {
  const isActive = activeKey === sortKey
  const ariaSort = isActive
    ? sortDir === "asc"
      ? "ascending"
      : "descending"
    : "none"

  return (
    <th aria-sort={ariaSort}>
      <button
        type="button"
        className={`sort-th ${isActive ? "sorted" : ""}`}
        onClick={() => onSort(sortKey, defaultDir)}
        title={`Sort by ${label}`}
      >
        <span>{label}</span>
        <span className="sort-indicator" aria-hidden="true">
          {isActive ? (sortDir === "asc" ? "↑" : "↓") : "↕"}
        </span>
      </button>
    </th>
  )
}

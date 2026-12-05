import Button from "./Button"
import Icon from "./Icon"

export default function EntityControls({
  isAdmin,
  counts,
  activeFilter,
  onFilter,
  search,
  onSearch,
  placeholder,
  addLabel,
  onAdd,
  canAdd = true,
  showFilters,
  showAdd,
}: {
  isAdmin: boolean
  counts: [number, number, number]
  activeFilter: string
  onFilter: (filter: string) => void
  search: string
  onSearch: (query: string) => void
  placeholder: string
  addLabel: string
  onAdd: () => void
  canAdd?: boolean
  showFilters?: boolean
  showAdd?: boolean
}) {
  const displayFilters = showFilters ?? isAdmin
  const displayAdd = showAdd ?? (isAdmin && canAdd)

  const liveSummary = `Showing ${
    activeFilter === "active"
      ? `${counts[0]} active`
      : activeFilter === "inactive"
      ? `${counts[1]} inactive`
      : `${counts[2]} total`
  } records${search.trim() ? ` filtered by "${search.trim()}"` : ""}.`

  return (
    <div className="entity-controls">
      {displayFilters && (
        <div
          className="filter-tabs"
          role="tablist"
          aria-label="Record status filter"
        >
          {[
            ["active", `Active (${counts[0]})`],
            ["inactive", `Inactive (${counts[1]})`],
            ["all", `All (${counts[2]})`],
          ].map(([value, label]) => (
            <button
              type="button"
              role="tab"
              aria-selected={activeFilter === value}
              className={activeFilter === value ? "selected" : ""}
              onClick={() => onFilter(value)}
              key={value}
            >
              {label}
            </button>
          ))}
        </div>
      )}
      <div className="entity-actions">
        <label className="entity-search">
          <Icon name="search" size={16} />
          <input
            value={search}
            onChange={(event) => onSearch(event.target.value)}
            placeholder={placeholder}
            aria-label={placeholder}
          />
          {search.length > 0 && (
            <button
              type="button"
              className="icon-button"
              onClick={() => onSearch("")}
              aria-label="Clear search"
              title="Clear search"
              style={{
                padding: 2,
                color: "var(--muted)",
                display: "inline-flex",
                alignItems: "center",
                justifyContent: "center",
              }}
            >
              <Icon name="x" size={14} />
            </button>
          )}
        </label>
        {displayAdd && (
          <Button icon="plus" onClick={onAdd} disabled={!canAdd}>
            {addLabel}
          </Button>
        )}
      </div>
      <span
        aria-live="polite"
        style={{
          position: "absolute",
          width: 1,
          height: 1,
          padding: 0,
          margin: -1,
          overflow: "hidden",
          clip: "rect(0, 0, 0, 0)",
          whiteSpace: "nowrap",
          border: 0,
        }}
      >
        {liveSummary}
      </span>
    </div>
  )
}

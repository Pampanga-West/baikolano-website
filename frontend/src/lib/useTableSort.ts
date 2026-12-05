import { useMemo, useState } from "react"

export type SortDirection = "asc" | "desc"
export type SortValueType = "string" | "number" | "date"

export interface SortSpec {
  value: string | number | null | undefined
  type?: SortValueType
}

export function useTableSort<K extends string>(
  initialKey: K | null = null,
  initialDir: SortDirection = "asc"
) {
  const [sortKey, setSortKey] = useState<K | null>(initialKey)
  const [sortDir, setSortDir] = useState<SortDirection>(initialDir)

  const toggleSort = (key: K, defaultDir: SortDirection = "asc") => {
    if (sortKey !== key) {
      setSortKey(key)
      setSortDir(defaultDir)
      return
    }
    if (sortDir === defaultDir) {
      setSortDir(defaultDir === "asc" ? "desc" : "asc")
      return
    }
    setSortKey(null)
    setSortDir(initialDir)
  }

  return { sortKey, sortDir, toggleSort }
}

function parseSortableNumber(val: string | number | null | undefined): number {
  if (typeof val === "number") return Number.isFinite(val) ? val : Number.NEGATIVE_INFINITY
  const raw = String(val ?? "").replace(/[^0-9.-]/g, "")
  const parsed = Number(raw)
  return Number.isFinite(parsed) && raw !== "" ? parsed : Number.NEGATIVE_INFINITY
}

function parseSortableDate(val: string | number | null | undefined): number {
  const str = String(val ?? "").trim()
  if (!str || str === "—") return Number.NEGATIVE_INFINITY
  const ts = Date.parse(str)
  return Number.isFinite(ts) ? ts : Number.NEGATIVE_INFINITY
}

export function compareSortSpecs(a: SortSpec, b: SortSpec, dir: SortDirection): number {
  const type = a.type ?? b.type ?? "string"
  let cmp = 0

  if (type === "number") {
    cmp = parseSortableNumber(a.value) - parseSortableNumber(b.value)
  } else if (type === "date") {
    cmp = parseSortableDate(a.value) - parseSortableDate(b.value)
  } else {
    const sa = String(a.value ?? "").trim()
    const sb = String(b.value ?? "").trim()
    cmp = sa.localeCompare(sb, undefined, { numeric: true, sensitivity: "base" })
  }

  return dir === "asc" ? cmp : -cmp
}

export function useSortedRows<T, K extends string>(
  rows: T[],
  sortKey: K | null,
  sortDir: SortDirection,
  getSpec: (row: T, key: K) => SortSpec
): T[] {
  return useMemo(() => {
    if (!sortKey) return rows
    return [...rows].sort((a, b) =>
      compareSortSpecs(getSpec(a, sortKey), getSpec(b, sortKey), sortDir)
    )
  }, [rows, sortKey, sortDir, getSpec])
}

import { useEffect, useMemo, useState } from "react"
import {
  fetchAuditLogsFromSupabase,
  fetchCustomerBalancesFromSupabase,
  fetchCustomersFromSupabase,
  fetchEmployeesFromSupabase,
  fetchProductsFromSupabase,
  fetchSalesFromSupabase,
  formatMoney,
} from "../backend/supabaseClient"
import Button from "../components/Button"
import Icon from "../components/Icon"
import { useAuth } from "../contexts/AuthContext"
import { modules, roleData, stats as fallbackStats } from "../lib/data"
import type { AppView, IconName, Role } from "../lib/types"

interface LiveKpis {
  customersCount: number
  productsCount: number
  employeesCount: number
  salesCount: number
  totalSalesValue: number
  outstandingBalance: number
}

interface ActivityFeedItem {
  title: string
  desc: string
  time: string
  icon: IconName
}

function formatRelativeTime(iso?: string): string {
  if (!iso) return "now"
  const diffMs = Date.now() - new Date(iso).getTime()
  if (isNaN(diffMs) || diffMs < 0) return "now"
  const mins = Math.floor(diffMs / 60000)
  if (mins < 1) return "just now"
  if (mins < 60) return `${mins}m`
  const hrs = Math.floor(mins / 60)
  if (hrs < 24) return `${hrs}h`
  const days = Math.floor(hrs / 24)
  return `${days}d`
}

function iconForTable(table?: string): IconName {
  const t = (table || "").toLowerCase()
  if (t === "customer") return "users"
  if (t === "product" || t === "pricehist") return "package"
  if (t === "employee" || t === "job" || t === "department" || t === "jobhistory") return "briefcase"
  if (t === "sales" || t === "salesdetail" || t === "payment") return "check"
  return "shield"
}

export default function DashboardPage({
  role,
  goUsers,
  goToModule,
  userRights = [],
}: {
  role: Role
  goUsers: () => void
  goToModule?: (module: AppView) => void
  userRights?: string[]
}) {
  const { user } = useAuth()
  const person = roleData[role] || roleData.User
  const userGreeting = user?.email || person.name

  const [kpis, setKpis] = useState<LiveKpis | null>(null)
  const [recentActivity, setRecentActivity] = useState<ActivityFeedItem[]>([
    { title: "System ledger ready", desc: "Connected to Hope, Inc. ERP", time: "now", icon: "check" },
    { title: "Sales & Receivables", desc: "Real-time invoice tracking active", time: "live", icon: "report" },
    { title: "Catalog & HR sync", desc: "Effective-dated pricing & timeline", time: "live", icon: "package" },
  ])

  const todayFormatted = useMemo(() => {
    try {
      return new Date().toLocaleDateString("en-US", {
        weekday: "long",
        month: "short",
        day: "numeric",
      })
    } catch {
      return "Today"
    }
  }, [])

  useEffect(() => {
    let active = true
    Promise.all([
      fetchCustomersFromSupabase({ status: "active" }).catch(() => null),
      fetchProductsFromSupabase({ status: "active" }).catch(() => null),
      fetchEmployeesFromSupabase({ status: "active" }).catch(() => null),
      fetchSalesFromSupabase({ status: "active" }).catch(() => null),
      fetchCustomerBalancesFromSupabase().catch(() => null),
      role === "Superadmin"
        ? fetchAuditLogsFromSupabase({ limit: 4 }).catch(() => null)
        : Promise.resolve(null),
    ]).then(([custs, prods, emps, sales, balances, auditRes]) => {
      if (!active) return
      if (custs || prods || emps || sales) {
        const totalSalesValue = (sales || []).reduce(
          (sum, row) => sum + (Number(row.total) || 0),
          0
        )
        const outstandingBalance = (balances || []).reduce(
          (sum, row) => sum + (Number(row.balance) || 0),
          0
        )
        setKpis({
          customersCount: custs ? custs.length : 0,
          productsCount: prods ? prods.length : 0,
          employeesCount: emps ? emps.length : 0,
          salesCount: sales ? sales.length : 0,
          totalSalesValue,
          outstandingBalance,
        })
      }

      if (auditRes?.logs?.length) {
        setRecentActivity(
          auditRes.logs.slice(0, 3).map((entry) => ({
            title: `${(entry.table_name || "record").toUpperCase()} · ${entry.action}`,
            desc: `${entry.record_key || "—"} by ${entry.action_by || "system"}`,
            time: formatRelativeTime(entry.action_at),
            icon: iconForTable(entry.table_name),
          }))
        )
      } else if (sales && sales.length > 0) {
        setRecentActivity(
          sales.slice(0, 3).map((sale) => ({
            title: `Order ${sale.transno}`,
            desc: `${sale.customer} · ${sale.formattedTotal || formatMoney(sale.total || 0)}`,
            time: sale.salesdate || "active",
            icon: "check",
          }))
        )
      }
    })
    return () => {
      active = false
    }
  }, [role])

  const liveStats = useMemo(() => {
    if (!kpis) return fallbackStats
    return [
      {
        label: "Active Customers",
        value: kpis.customersCount.toLocaleString(),
        change: "Live ledger",
        icon: "users" as IconName,
        accent: "blue",
      },
      {
        label: "Active Products",
        value: kpis.productsCount.toLocaleString(),
        change: `${kpis.employeesCount} staff`,
        icon: "package" as IconName,
        accent: "green",
      },
      {
        label: "Active Sales Orders",
        value: kpis.salesCount.toLocaleString(),
        change:
          kpis.outstandingBalance > 0
            ? `${formatMoney(kpis.outstandingBalance)} open`
            : "All settled",
        icon: "briefcase" as IconName,
        accent: "amber",
      },
      {
        label: "Active Sales Volume",
        value: formatMoney(kpis.totalSalesValue),
        change: "+ Live",
        icon: "report" as IconName,
        accent: "violet",
      },
    ]
  }, [kpis])

  const visibleModules = useMemo(() => {
    if (role !== "User" || !userRights || !userRights.length) return modules
    const hasCustomer = userRights.some((r) => r.toLowerCase().includes("customer"))
    const hasProduct = userRights.some((r) => r.toLowerCase().includes("product") || r.toLowerCase().includes("price"))
    const hasHr = userRights.some((r) => r.toLowerCase().includes("job") || r.toLowerCase().includes("department") || r.toLowerCase().includes("employee"))
    const hasSales = userRights.some((r) => r.toLowerCase().includes("sale") || r.toLowerCase().includes("payment"))
    return modules.filter((m) => {
      if (m.target === "customers") return hasCustomer
      if (m.target === "products") return hasProduct
      if (m.target === "hr") return hasHr
      if (m.target === "sales") return hasSales
      return true
    })
  }, [role, userRights])

  return (
    <div className="page">
      <div className="page-heading">
        <div>
          <span>Overview</span>
          <div className="page-title">Dashboard</div>
          <p>Here’s what’s happening across Hope, Inc. today.</p>
        </div>
        <div className="date-chip">{todayFormatted}</div>
      </div>
      <div className="welcome">
        <span className="welcome-icon">
          <Icon name="sparkle" />
        </span>
        <div>
          <b>Welcome back, {userGreeting}!</b>
          <p>{person.banner}</p>
        </div>
      </div>
      <div className="stats-grid">
        {liveStats.map((stat) => (
          <article className="stat-card" key={stat.label}>
            <div className="stat-top">
              <span className={`module-icon icon-${stat.accent}`}>
                <Icon name={stat.icon} />
              </span>
              <span className={stat.change.includes("+") ? "positive" : ""}>
                {stat.change}
              </span>
            </div>
            <b>{stat.value}</b>
            <p>{stat.label}</p>
            <div className={`sparkline spark-${stat.accent}`}>
              <i></i>
              <i></i>
              <i></i>
              <i></i>
              <i></i>
              <i></i>
              <i></i>
            </div>
          </article>
        ))}
      </div>
      <div className="dashboard-grid">
        <section className="panel">
          <div className="panel-heading">
            <div>
              <b>Quick actions</b>
              <p>Jump back into your daily work.</p>
            </div>
            <button onClick={() => goToModule?.("reports")} style={{ cursor: "pointer" }}>
              Reports
            </button>
          </div>
          <div className="quick-grid">
            {visibleModules.map((item) => (
              <button
                className="quick-action"
                onClick={() => goToModule?.(item.target)}
                key={item.name}
              >
                <span className={`module-icon icon-${item.accent}`}>
                  <Icon name={item.icon} />
                </span>
                <span>
                  <b>{item.name}</b>
                  <small>{`Manage ${item.name.toLowerCase()}`}</small>
                </span>
                <Icon name="chevron" size={16} />
              </button>
            ))}
          </div>
        </section>
        <section className="panel activity-panel">
          <div className="panel-heading">
            <div>
              <b>Recent activity</b>
              <p>Latest updates from your team.</p>
            </div>
            {role === "Superadmin" ? (
              <button onClick={() => goToModule?.("audit")} style={{ cursor: "pointer" }}>
                View all
              </button>
            ) : (
              <button onClick={() => goToModule?.("sales")} style={{ cursor: "pointer" }}>
                View sales
              </button>
            )}
          </div>
          {recentActivity.map((item) => (
            <div className="activity" key={`${item.title}-${item.desc}`}>
              <span>
                <Icon name={item.icon} size={16} />
              </span>
              <div>
                <b>{item.title}</b>
                <small>{item.desc}</small>
              </div>
              <time>{item.time}</time>
            </div>
          ))}
          {role !== "User" && (
            <div style={{ display: "flex", gap: 8, marginTop: 12 }}>
              <Button
                variant="secondary"
                className="full manage-btn"
                onClick={goUsers}
              >
                Manage users
              </Button>
              {role === "Superadmin" && (
                <Button
                  variant="secondary"
                  icon="shield"
                  className="full manage-btn"
                  onClick={() => goToModule?.("audit")}
                >
                  Audit log
                </Button>
              )}
            </div>
          )}
        </section>
      </div>
    </div>
  )
}

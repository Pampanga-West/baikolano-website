import type { CSSProperties, ReactNode } from "react"
import type { IconName } from "../lib/types"
import Icon from "./Icon"

export default function Button({
  children,
  variant = "primary",
  icon,
  onClick,
  disabled,
  className = "",
  type = "button",
  style,
  title,
  ariaLabel,
}: {
  children: ReactNode
  variant?: "primary" | "secondary" | "ghost" | "danger" | "dark"
  icon?: IconName
  onClick?: () => void
  disabled?: boolean
  className?: string
  type?: "button" | "submit"
  style?: CSSProperties
  title?: string
  ariaLabel?: string
}) {
  return (
    <button
      type={type}
      className={`btn btn-${variant} ${className}`}
      onClick={onClick}
      disabled={disabled}
      style={style}
      title={title}
      aria-label={ariaLabel}
    >
      {icon && <Icon name={icon} size={17} />}
      <span>{children}</span>
    </button>
  )
}

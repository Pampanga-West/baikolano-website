import { useEffect, useRef, type ReactNode } from "react"
import Icon from "./Icon"

const activeModalStack: symbol[] = []

function getFocusableElements(container: HTMLElement): HTMLElement[] {
  const selector = [
    "a[href]",
    "button:not([disabled])",
    "input:not([disabled]):not([type='hidden'])",
    "select:not([disabled])",
    "textarea:not([disabled])",
    "[tabindex]:not([tabindex='-1'])",
  ].join(", ")

  return Array.from(container.querySelectorAll<HTMLElement>(selector)).filter(
    (el) => el.offsetParent !== null || el === document.activeElement
  )
}

export default function ModalShell({
  title,
  subtitle,
  children,
  footer,
  close,
  wide = false,
  className = "",
}: {
  title: string
  subtitle?: string
  children: ReactNode
  footer?: ReactNode
  close?: () => void
  wide?: boolean
  className?: string
}) {
  const dialogRef = useRef<HTMLElement | null>(null)
  const closeRef = useRef(close)
  closeRef.current = close

  useEffect(() => {
    const modalId = Symbol("modal")
    const previouslyFocused = document.activeElement as HTMLElement | null
    activeModalStack.push(modalId)

    // Move initial focus inside dialog if focus is outside
    const dialog = dialogRef.current
    if (dialog && !dialog.contains(document.activeElement)) {
      const focusables = getFocusableElements(dialog)
      const target = focusables[0] || dialog
      target.focus({ preventScroll: true })
    }

    const handleKeyDown = (event: KeyboardEvent) => {
      // Only handle keyboard controls for the topmost modal in stacked dialogs
      if (activeModalStack[activeModalStack.length - 1] !== modalId) return

      if (event.key === "Escape" && closeRef.current) {
        event.preventDefault()
        event.stopPropagation()
        closeRef.current()
        return
      }

      if (event.key === "Tab" && dialogRef.current) {
        const focusables = getFocusableElements(dialogRef.current)
        if (!focusables.length) {
          event.preventDefault()
          dialogRef.current.focus()
          return
        }
        const first = focusables[0]
        const last = focusables[focusables.length - 1]
        if (event.shiftKey) {
          if (
            document.activeElement === first ||
            !dialogRef.current.contains(document.activeElement)
          ) {
            event.preventDefault()
            last.focus()
          }
        } else if (
          document.activeElement === last ||
          !dialogRef.current.contains(document.activeElement)
        ) {
          event.preventDefault()
          first.focus()
        }
      }
    }

    document.addEventListener("keydown", handleKeyDown, true)
    return () => {
      document.removeEventListener("keydown", handleKeyDown, true)
      const idx = activeModalStack.lastIndexOf(modalId)
      if (idx !== -1) {
        activeModalStack.splice(idx, 1)
      }
      if (previouslyFocused && previouslyFocused.isConnected) {
        previouslyFocused.focus({ preventScroll: true })
      }
    }
  }, [])

  return (
    <div
      className="modal-backdrop"
      onClick={(e) => {
        if (e.target === e.currentTarget && close) {
          close()
        }
      }}
    >
      <section
        ref={dialogRef}
        tabIndex={-1}
        className={`module-modal ${
          wide ? "module-modal-wide" : ""
        } ${className}`}
        role="dialog"
        aria-modal="true"
        aria-label={title}
        onClick={(e) => e.stopPropagation()}
      >
        <div className="module-modal-head">
          <div>
            <div className="modal-title">{title}</div>
            {subtitle && <p>{subtitle}</p>}
          </div>
          <button
            className="icon-button"
            type="button"
            onClick={close}
            aria-label="Close"
          >
            <Icon name="x" />
          </button>
        </div>
        <div className="module-modal-body">{children}</div>
        {footer && <div className="module-modal-footer">{footer}</div>}
      </section>
    </div>
  )
}

import { createContext, useContext, useEffect, useRef, useState, type ReactNode } from "react"
import { flushSync } from "react-dom"

export type Theme = "light" | "dark"

export type ThemeOrigin = { x: number; y: number }

interface ThemeContextType {
  theme: Theme
  setTheme: (theme: Theme, origin?: ThemeOrigin) => void
  toggleTheme: (origin?: ThemeOrigin) => void
}

const ThemeContext = createContext<ThemeContextType | undefined>(undefined)

const THEME_STORAGE_KEY = "hope_app_theme"

export function ThemeProvider({ children }: { children: ReactNode }) {
  const [theme, setThemeState] = useState<Theme>(() => {
    try {
      const saved = localStorage.getItem(THEME_STORAGE_KEY)
      if (saved === "light" || saved === "dark") {
        return saved
      }
    } catch {
      // fallback
    }
    // Light mode is explicitly the default unless chosen otherwise
    return "light"
  })

  const applyRootTheme = (nextTheme: Theme) => {
    const root = document.documentElement
    root.setAttribute("data-theme", nextTheme)
    if (nextTheme === "dark") {
      root.classList.add("dark")
      root.style.colorScheme = "dark"
    } else {
      root.classList.remove("dark")
      root.style.colorScheme = "light"
    }
  }

  useEffect(() => {
    applyRootTheme(theme)
    try {
      localStorage.setItem(THEME_STORAGE_KEY, theme)
    } catch {
      // ignore storage error
    }
  }, [theme])

  const transitionTimerRef = useRef<number | null>(null)

  const triggerThemeTransition = () => {
    if (typeof window === "undefined") return
    if (window.matchMedia?.("(prefers-reduced-motion: reduce)")?.matches) return
    const root = document.documentElement
    root.classList.add("theme-transitioning")
    if (transitionTimerRef.current !== null) {
      window.clearTimeout(transitionTimerRef.current)
    }
    transitionTimerRef.current = window.setTimeout(() => {
      root.classList.remove("theme-transitioning")
      transitionTimerRef.current = null
    }, 380)
  }

  useEffect(() => {
    return () => {
      if (transitionTimerRef.current !== null) {
        window.clearTimeout(transitionTimerRef.current)
      }
    }
  }, [])

  const runThemeChange = (nextTheme: Theme, origin?: ThemeOrigin) => {
    const prefersReducedMotion =
      typeof window !== "undefined" &&
      window.matchMedia?.("(prefers-reduced-motion: reduce)").matches

    const startViewTransition =
      typeof document !== "undefined"
        ? (
            document as Document & {
              startViewTransition?: (cb: () => void) => { ready: Promise<void> }
            }
          ).startViewTransition?.bind(document)
        : undefined

    if (!prefersReducedMotion && startViewTransition) {
      const x = origin?.x ?? window.innerWidth - 96
      const y = origin?.y ?? 36
      const maxRadius = Math.hypot(
        Math.max(x, window.innerWidth - x),
        Math.max(y, window.innerHeight - y)
      )

      const transition = startViewTransition(() => {
        applyRootTheme(nextTheme)
        flushSync(() => {
          setThemeState(nextTheme)
        })
      })

      transition.ready
        .then(() => {
          document.documentElement.animate(
            {
              clipPath: [
                `circle(0px at ${x}px ${y}px)`,
                `circle(${maxRadius}px at ${x}px ${y}px)`,
              ],
            },
            {
              duration: 520,
              easing: "cubic-bezier(0.22, 1, 0.36, 1)",
              pseudoElement: "::view-transition-new(root)",
            }
          )
        })
        .catch(() => {
          // ignore if transition is skipped
        })
      return
    }

    triggerThemeTransition()
    setThemeState(nextTheme)
  }

  const setTheme = (newTheme: Theme, origin?: ThemeOrigin) => {
    if (newTheme === theme) return
    runThemeChange(newTheme, origin)
  }

  const toggleTheme = (origin?: ThemeOrigin) => {
    const nextTheme: Theme = theme === "dark" ? "light" : "dark"
    runThemeChange(nextTheme, origin)
  }

  return (
    <ThemeContext.Provider value={{ theme, setTheme, toggleTheme }}>
      {children}
    </ThemeContext.Provider>
  )
}

export function useTheme() {
  const context = useContext(ThemeContext)
  if (!context) {
    throw new Error("useTheme must be used within a ThemeProvider")
  }
  return context
}

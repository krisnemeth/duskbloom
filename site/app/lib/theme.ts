// Light, dark or the system's. A choice is kept in localStorage; with
// none, the page follows the system (layout.tsx applies it before paint).
export type ThemeChoice = "light" | "dark" | "system";

const query = "(prefers-color-scheme: dark)";
const listeners = new Set<() => void>();

export function getThemeChoice(): ThemeChoice {
  const stored = localStorage.getItem("theme");
  return stored === "light" || stored === "dark" ? stored : "system";
}

function apply(choice: ThemeChoice) {
  const dark = choice === "system" ? matchMedia(query).matches : choice === "dark";
  document.documentElement.classList.toggle("dark", dark);
}

export function subscribeTheme(listener: () => void) {
  listeners.add(listener);
  const media = matchMedia(query);
  const onSystem = () => { if (getThemeChoice() === "system") apply("system"); };
  media.addEventListener("change", onSystem);
  return () => {
    listeners.delete(listener);
    media.removeEventListener("change", onSystem);
  };
}

/** Switches through a View Transition, so the page crossfades instead of
 * snapping (see globals.css); instantly where that's unsupported or with
 * reduced motion. */
export async function setThemeChoice(choice: ThemeChoice) {
  const commit = () => {
    if (choice === "system") localStorage.removeItem("theme");
    else localStorage.setItem("theme", choice);
    apply(choice);
    listeners.forEach((l) => l());
  };
  if (!document.startViewTransition || matchMedia("(prefers-reduced-motion: reduce)").matches) {
    commit();
    return;
  }
  await document.startViewTransition(commit).finished.catch(() => {});
}

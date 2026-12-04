// Scrolls the page ourselves rather than leaving it to the browser's
// smooth scrolling, so section links behave the same everywhere (as on
// the portfolio).
export function scrollToY(targetY: number) {
  const target = Math.max(0, targetY);
  if (matchMedia("(prefers-reduced-motion: reduce)").matches) {
    window.scrollTo({ top: target, behavior: "instant" });
    return;
  }
  const start = window.scrollY;
  const distance = target - start;
  if (Math.abs(distance) < 1) return;
  const duration = 500;
  const began = performance.now();
  function step(now: number) {
    const t = Math.min((now - began) / duration, 1);
    window.scrollTo({ top: start + distance * (1 - Math.pow(1 - t, 3)), behavior: "instant" });
    if (t < 1) requestAnimationFrame(step);
  }
  requestAnimationFrame(step);
}

// Gap between the navbar and a section's content once scrolled to it.
const GAP = 24;

/** The navbar's bottom edge in the viewport, as it is when closed (its
 * top row, padding and border), so an open menu doesn't move it. */
function navbarBottom() {
  const pill = document.querySelector<HTMLElement>("[data-navbar]");
  const row = pill?.querySelector<HTMLElement>("[data-navbar-row]");
  if (!pill || !row) return 0;
  const style = getComputedStyle(pill);
  return row.getBoundingClientRect().bottom + parseFloat(style.paddingBottom) + parseFloat(style.borderBottomWidth);
}

/** Where scrolling to a section lands: its content (inside its top
 * padding, or a `data-section-start` element) 24px under the navbar. */
export function sectionY(id: string) {
  const section = document.getElementById(id);
  if (!section) return null;
  const start = section.querySelector<HTMLElement>("[data-section-start]");
  const top = start
    ? start.getBoundingClientRect().top
    : section.getBoundingClientRect().top + (parseFloat(getComputedStyle(section).paddingTop) || 0);
  return top + window.scrollY - navbarBottom() - GAP;
}

export function scrollToSection(id: string) {
  const y = sectionY(id);
  if (y !== null) scrollToY(y);
}

/** A plain left click, not one meant to open a new tab. */
export function isPlainClick(e: React.MouseEvent) {
  return e.button === 0 && !e.metaKey && !e.ctrlKey && !e.shiftKey && !e.altKey;
}

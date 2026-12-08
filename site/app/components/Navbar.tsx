"use client";

import Image from "next/image";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useRef, useState, useSyncExternalStore } from "react";
import { isPlainClick, scrollToSection, scrollToY, sectionY } from "../lib/scroll";
import { getThemeChoice, setThemeChoice, subscribeTheme, type ThemeChoice } from "../lib/theme";
import { CheckIcon, CloseIcon, DownloadIcon, MenuIcon, MonitorIcon, MoonIcon, SunIcon } from "./icons";

// Sections in page order; the indicator dots rely on it.
const LINKS = [
  { id: "showcase", label: "Showcase" },
  { id: "overview", label: "Overview" },
  { id: "installation", label: "Installation" },
  { id: "features", label: "Features" },
  { id: "about", label: "About" },
];

const THEMES = [
  { value: "light", label: "Light", Icon: SunIcon },
  { value: "dark", label: "Dark", Icon: MoonIcon },
  { value: "system", label: "System", Icon: MonitorIcon },
] as const;

// How far before a section the dot starts crossfading onto its link.
const FADE_DISTANCE = 400;

function subscribeScroll(callback: () => void) {
  addEventListener("scroll", callback, { passive: true });
  return () => removeEventListener("scroll", callback);
}

const clamp = (v: number, min: number, max: number) => Math.min(Math.max(v, min), max);
const cx = (...classes: (string | false | undefined)[]) => classes.filter(Boolean).join(" ");

const ICON_BUTTON =
  "flex size-9 items-center justify-center rounded-full border border-line text-text transition-colors hover:bg-text/5";
const OPTION =
  "flex items-center gap-2 rounded-full px-4 py-3 text-left text-base font-medium text-text transition-colors hover:bg-text/5 md:px-4 md:py-2 md:text-sm";

/** Opens and closes a section of the island: its height eases from
 * nothing to its content's (grid rows 0fr → 1fr), and the content fades
 * and slides in alongside. `inert` while closed keeps it out of tab order. */
function Expander({ open, id, children }: { open: boolean; id: string; children: React.ReactNode }) {
  return (
    <div
      id={id}
      inert={!open}
      className={cx(
        "grid transition-[grid-template-rows] duration-300 ease-out motion-reduce:transition-none",
        open ? "grid-rows-[1fr]" : "grid-rows-[0fr]",
      )}
    >
      <div className="min-h-0 overflow-hidden">
        <div className={cx("pt-3 transition duration-300 ease-out motion-reduce:transition-none", open ? "translate-y-0 opacity-100" : "-translate-y-2 opacity-0")}>
          {children}
        </div>
      </div>
    </div>
  );
}

/**
 * A full-width glass bar, built like krisnemeth's portfolio navbar: the
 * logo, the sections with a dot marking where you are, GitHub, and the
 * theme. The theme choices and, on phones, the menu open as further
 * sections of the bar itself, with the rest of the page blurred behind it.
 */
export default function Navbar() {
  const [menuOpen, setMenuOpen] = useState(false);
  const [themeOpen, setThemeOpen] = useState(false);
  const expanded = menuOpen || themeOpen;
  const themeTrigger = useRef<HTMLButtonElement | null>(null);
  const menuButton = useRef<HTMLButtonElement>(null);
  const dots = useRef<(HTMLSpanElement | null)[]>([]);
  const theme = useSyncExternalStore<ThemeChoice>(subscribeTheme, getThemeChoice, () => "system");
  const ThemeIcon = THEMES.find((t) => t.value === theme)!.Icon;
  const scrolled = useSyncExternalStore(subscribeScroll, () => window.scrollY > 4, () => false);

  const pathname = usePathname();
  const onChangelog = pathname === "/changelog";

  const closeAll = () => { setMenuOpen(false); setThemeOpen(false); };

  function onSectionClick(e: React.MouseEvent<HTMLAnchorElement>, id: string) {
    closeAll();
    // On another page, the link goes home and lands on the section there.
    if (!isPlainClick(e) || !document.getElementById(id)) return;
    e.preventDefault();
    history.pushState(null, "", `#${id}`);
    scrollToSection(id);
  }

  function onLogoClick(e: React.MouseEvent<HTMLAnchorElement>) {
    if (!isPlainClick(e) || pathname !== "/") return;
    e.preventDefault();
    closeAll();
    history.pushState(null, "", location.pathname);
    scrollToY(0);
  }

  function toggleTheme(e: React.MouseEvent<HTMLButtonElement>) {
    themeTrigger.current = e.currentTarget;
    setThemeOpen((open) => !open);
  }

  // Arriving with a #section in the URL scrolls there the same way.
  useEffect(() => {
    const id = location.hash.slice(1);
    if (!id) return;
    const frame = requestAnimationFrame(() => scrollToSection(id));
    return () => cancelAnimationFrame(frame);
  }, []);

  // One dot per link, each crossfading its opacity with the scroll: it
  // lands on a link exactly where clicking that link would scroll to.
  useEffect(() => {
    let frame = 0;
    function update() {
      frame = 0;
      const starts = LINKS.map((link) => sectionY(link.id) ?? Infinity);
      const y = window.scrollY;
      let current = -1;
      starts.forEach((start, i) => { if (y >= start - 1) current = i; });
      let position = current;
      if (current < starts.length - 1) {
        const toNext = starts[current + 1] - y;
        if (toNext < FADE_DISTANCE) position = current + clamp(1 - toNext / FADE_DISTANCE, 0, 1);
      }
      dots.current.forEach((dot, i) => {
        if (dot) dot.style.opacity = String(clamp(1 - Math.abs(position - i), 0, 1));
      });
    }
    const schedule = () => { if (!frame) frame = requestAnimationFrame(update); };
    schedule();
    addEventListener("scroll", schedule, { passive: true });
    addEventListener("resize", schedule);
    return () => {
      removeEventListener("scroll", schedule);
      removeEventListener("resize", schedule);
      if (frame) cancelAnimationFrame(frame);
    };
  }, []);

  // While the island is open: the page doesn't scroll, Escape closes the
  // theme panel first, then the menu (returning focus to what opened it),
  // and crossing the phone/desktop breakpoint closes everything.
  useEffect(() => {
    if (!expanded) return;
    const root = document.documentElement;
    const overflow = root.style.overflow;
    root.style.overflow = "hidden";
    function onKey(e: KeyboardEvent) {
      if (e.key !== "Escape" || e.defaultPrevented) return;
      if (themeOpen) { setThemeOpen(false); themeTrigger.current?.focus(); }
      else { setMenuOpen(false); menuButton.current?.focus(); }
    }
    const desktop = matchMedia("(min-width: 48rem)");
    desktop.addEventListener("change", closeAll);
    document.addEventListener("keydown", onKey);
    return () => {
      root.style.overflow = overflow;
      desktop.removeEventListener("change", closeAll);
      document.removeEventListener("keydown", onKey);
    };
  }, [expanded, themeOpen]);

  const themeButton = (
    <button
      type="button"
      className={cx(ICON_BUTTON, themeOpen && "bg-text/5")}
      aria-label="Theme"
      aria-expanded={themeOpen}
      aria-controls="navbar-theme"
      onClick={toggleTheme}
    >
      <ThemeIcon />
    </button>
  );

  // Clear over the top of the page; frosted, with a hairline, once
  // there's page underneath it (or the island is open).
  const solid = scrolled || expanded;

  return (
    <header className="fixed inset-x-0 top-0 z-50 text-text">
      {/* Blurs the page behind the open island; tapping it closes it. */}
      <div
        aria-hidden
        onClick={closeAll}
        className={cx(
          "fixed inset-0 bg-black/30 backdrop-blur-md transition-opacity duration-300 ease-out motion-reduce:transition-none",
          expanded ? "opacity-100" : "pointer-events-none opacity-0",
        )}
      />

      <div
        data-navbar
        className={cx(
          "relative border-b py-3 transition-[background-color,border-color,box-shadow] duration-300 ease-out",
          solid
            ? "border-line bg-paper/75 shadow-[0_10px_30px_-24px_rgb(13_14_16/0.45)] backdrop-blur-xl"
            : "border-transparent bg-transparent",
        )}
      >
        <div className="mx-auto flex max-w-[76rem] flex-col px-6">
        <div data-navbar-row className="flex items-center justify-between gap-4">
          <Link href="/" onClick={onLogoClick} className="flex items-center gap-2.5 rounded-full pl-1">
            <Image src="/icon.png" alt="" width={28} height={28} className="-my-1" />
            <span className="font-serif text-[1.5rem] italic leading-none tracking-[-0.01em]">lull</span>
          </Link>

          <div className="flex items-center gap-4">
            <nav aria-label="Sections" className="hidden items-center gap-1 md:flex">
              {LINKS.map((link, i) => (
                <Link
                  key={link.id}
                  href={`/#${link.id}`}
                  onClick={(e) => onSectionClick(e, link.id)}
                  className="relative rounded-full px-4 py-2 text-sm font-medium text-muted transition-colors hover:text-text"
                >
                  <span
                    ref={(el) => { dots.current[i] = el; }}
                    aria-hidden
                    className="absolute left-1 top-1/2 size-1.5 -translate-y-1/2 rounded-full bg-text"
                    style={{ opacity: 0 }}
                  />
                  {link.label}
                </Link>
              ))}
              <Link
                href="/changelog"
                aria-current={onChangelog ? "page" : undefined}
                onClick={closeAll}
                className={cx("relative rounded-full px-4 py-2 text-sm font-medium transition-colors hover:text-text", onChangelog ? "text-text" : "text-muted")}
              >
                {onChangelog && <span aria-hidden className="absolute left-1 top-1/2 size-1.5 -translate-y-1/2 rounded-full bg-text" />}
                Changelog
              </Link>
            </nav>

            <div className="flex items-center gap-2">
              <Link
                href="/#installation"
                onClick={(e) => onSectionClick(e, "installation")}
                className="hidden h-8 items-center gap-1.5 rounded-full bg-text px-3.5 text-sm font-medium text-paper transition-opacity hover:opacity-90 md:inline-flex"
              >
                <DownloadIcon className="size-4" />
                Download
              </Link>
              <div className="hidden md:block">{themeButton}</div>
              <button
                ref={menuButton}
                type="button"
                className={cx(ICON_BUTTON, "md:hidden")}
                aria-label={menuOpen ? "Close menu" : "Menu"}
                aria-expanded={menuOpen}
                aria-controls="navbar-menu"
                onClick={() => { setMenuOpen((open) => !open); setThemeOpen(false); }}
              >
                {menuOpen ? <CloseIcon /> : <MenuIcon />}
              </button>
            </div>
          </div>
        </div>

        {/* Phones: the menu grows the island downward. */}
        <div className="md:hidden">
          <Expander open={menuOpen} id="navbar-menu">
            <nav aria-label="Sections" className="flex flex-col gap-1 px-2 py-4">
              {LINKS.map((link) => (
                <Link
                  key={link.id}
                  href={`/#${link.id}`}
                  onClick={(e) => onSectionClick(e, link.id)}
                  className="rounded-full px-4 py-3 text-base font-medium text-text hover:bg-text/5"
                >
                  {link.label}
                </Link>
              ))}
              <Link
                href="/changelog"
                aria-current={onChangelog ? "page" : undefined}
                onClick={closeAll}
                className={cx("rounded-full px-4 py-3 text-base font-medium text-text hover:bg-text/5", onChangelog && "bg-text/5")}
              >
                Changelog
              </Link>
            </nav>
            <div className="flex items-center gap-2 p-2">
              <Link href="/#installation" onClick={(e) => onSectionClick(e, "installation")} className="inline-flex h-8 items-center gap-1.5 rounded-full bg-text px-3.5 text-sm font-medium text-paper">
                <DownloadIcon className="size-4" /> Download
              </Link>
              {themeButton}
            </div>
          </Expander>
        </div>

        {/* The theme choices, a further section below whatever is showing. */}
        <Expander open={themeOpen} id="navbar-theme">
          <div role="group" aria-label="Theme" className="flex flex-col gap-1 p-2 md:flex-row md:justify-end md:p-0">
            {THEMES.map(({ value, label, Icon }) => {
              const active = theme === value;
              return (
                <button
                  key={value}
                  type="button"
                  aria-pressed={active}
                  className={cx(OPTION, active && "bg-text/5")}
                  onClick={async () => {
                    if (!active) await setThemeChoice(value);
                    setThemeOpen(false);
                  }}
                >
                  <Icon />
                  {label}
                  {active && <CheckIcon className="ml-auto size-4 md:ml-0" />}
                </button>
              );
            })}
          </div>
        </Expander>
        </div>
      </div>
    </header>
  );
}

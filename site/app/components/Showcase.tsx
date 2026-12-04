"use client";

import { useEffect, useRef, useState } from "react";
import MacBook from "./MacBook";
import Dock from "./Dock";
import MenuBar from "./MenuBar";
import { PRESETS, STYLES } from "../content";

// The showcase: a MacBook sitting on the page, playing the app's own render
// of each style, each in one of the palettes. The laptop starts tipped back
// and settles flat as it scrolls into view. Then it pins 24px under the
// navbar and, as the page keeps scrolling, steps through every style before
// letting go. The buttons below switch styles too; the new video fades in
// once it's actually playing.

/** Where the stage pins: the navbar (61px) plus the 24px gap. */
const PIN_TOP = 85;
/** Scroll given to each style while pinned, in viewport heights. */
const STEP_VH = 40;
export default function Showcase() {
  const [active, setActive] = useState(0); // the style asked for
  const [shown, setShown] = useState(0); // the style whose video is visible
  const videos = useRef<(HTMLVideoElement | null)[]>([]);
  const stage = useRef<HTMLDivElement>(null);
  const track = useRef<HTMLElement>(null);
  const scrollStep = useRef(-1);

  // While pinned, the scroll picks the style: the track's extra height is
  // split evenly between them. Only a change of step switches, so a click
  // on a button holds until the scroll moves on to another style.
  useEffect(() => {
    const el = track.current;
    const pinned = stage.current;
    if (!el || !pinned) return;
    let raf = 0;
    const update = () => {
      raf = 0;
      const travel = el.offsetHeight - pinned.offsetHeight;
      const p = (PIN_TOP - el.getBoundingClientRect().top) / travel;
      if (p < 0 || p > 1) return;
      const step = Math.min(STYLES.length - 1, Math.floor(p * STYLES.length));
      if (step !== scrollStep.current) {
        scrollStep.current = step;
        setActive(step);
      }
    };
    const onScroll = () => { if (!raf) raf = requestAnimationFrame(update); };
    window.addEventListener("scroll", onScroll, { passive: true });
    window.addEventListener("resize", onScroll);
    return () => {
      window.removeEventListener("scroll", onScroll);
      window.removeEventListener("resize", onScroll);
      cancelAnimationFrame(raf);
    };
  }, []);

  // Scroll-driven tilt, written straight to a CSS variable (no re-renders).
  useEffect(() => {
    const el = stage.current;
    if (!el) return;
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      el.style.setProperty("--p", "1");
      return;
    }
    let raf = 0;
    const update = () => {
      raf = 0;
      const rect = el.getBoundingClientRect();
      const vh = window.innerHeight;
      // 0 while the stage's top is at the bottom of the screen, 1 once it
      // has risen to a fifth of the way down.
      const p = Math.min(1, Math.max(0, (vh - rect.top) / (vh * 0.8)));
      el.style.setProperty("--p", p.toFixed(3));
    };
    const onScroll = () => { if (!raf) raf = requestAnimationFrame(update); };
    update();
    window.addEventListener("scroll", onScroll, { passive: true });
    window.addEventListener("resize", onScroll);
    return () => {
      window.removeEventListener("scroll", onScroll);
      window.removeEventListener("resize", onScroll);
      cancelAnimationFrame(raf);
    };
  }, []);

  // Play the chosen style's video; pause the others once it's showing.
  useEffect(() => {
    const video = videos.current[active];
    if (!video) return;
    if (active === shown) {
      video.play().catch(() => {});
      return;
    }
    const onPlaying = () => setShown(active);
    video.addEventListener("playing", onPlaying, { once: true });
    video.currentTime = 0;
    video.play().catch(() => setShown(active));
    return () => video.removeEventListener("playing", onPlaying);
  }, [active, shown]);

  useEffect(() => {
    videos.current.forEach((v, i) => { if (v && i !== shown) v.pause(); });
  }, [shown]);

  return (
    <section ref={track} id="showcase" aria-label="Showcase: Lull's styles on a MacBook" className="relative scroll-mt-24 px-4 pt-8 sm:px-6">
      {/* Where the nav lands: the moment the stage pins. */}
      <div data-section-start aria-hidden />
      <div
        ref={stage}
        className="sticky mx-auto [--p:0]"
        // Narrow enough on short screens that the laptop, the buttons and
        // the line under them all fit below the navbar while pinned.
        style={{ top: PIN_TOP, maxWidth: "min(68rem, calc((100dvh - 250px) * 1.62))" }}
      >
        <div className="relative [perspective:2200px]">
          <div
            className="origin-bottom will-change-transform"
            style={{
              transform:
                "translateY(calc((1 - var(--p)) * 6%)) rotateX(calc((1 - var(--p)) * 24deg)) scale(calc(0.9 + var(--p) * 0.1))",
            }}
          >
            <MacBook>
              {STYLES.map((style, i) => (
                <video
                  key={style.id}
                  ref={(el) => { videos.current[i] = el; }}
                  className="absolute inset-0 h-full w-full object-cover transition-opacity duration-700"
                  style={{ opacity: i === shown ? 1 : 0 }}
                  src={`/videos/showcase/${style.id}.mp4`}
                  poster={`/videos/showcase/${style.id}.jpg`}
                  muted
                  loop
                  playsInline
                  preload={i === 0 ? "auto" : "metadata"}
                  aria-hidden
                  tabIndex={-1}
                />
              ))}
              <div className="grain" />
              <MenuBar />
              <Dock />
            </MacBook>
          </div>
        </div>

        {/* Style switcher */}
        <div className="relative mt-8 flex flex-wrap justify-center gap-2" role="radiogroup" aria-label="Style">
          {STYLES.map((style, i) => {
            const preset = PRESETS.find((p) => p.id === style.preset)!;
            return (
              <button
                key={style.id}
                role="radio"
                aria-checked={i === active}
                onClick={() => setActive(i)}
                title={`${style.name}: ${style.blurb} Shown in ${preset.name}.`}
                className={`flex items-center gap-2 rounded-full border py-1.5 pl-1.5 pr-3.5 text-[0.8125rem] transition-colors duration-200 ${
                  i === active
                    ? "border-text/25 bg-panel text-text shadow-[0_1px_2px_rgb(13_14_16/0.06)]"
                    : "border-line text-muted hover:border-faint hover:text-text"
                }`}
              >
                <span
                  aria-hidden
                  className="h-5 w-5 rounded-full ring-1 ring-black/10 dark:ring-white/15"
                  style={{ background: `linear-gradient(135deg, ${preset.colors[0]}, ${preset.colors[1]} 55%, ${preset.colors[2]})` }}
                />
                {style.name}
              </button>
            );
          })}
        </div>
        <p className="mt-5 text-center text-sm text-faint" aria-live="polite">
          {STYLES[active].blurb} Shown in {PRESETS.find((p) => p.id === STYLES[active].preset)!.name}; every palette fits every style.
        </p>
      </div>
      {/* The scroll the styles step through while the stage is pinned */}
      <div aria-hidden style={{ height: `${STYLES.length * STEP_VH}vh` }} />
    </section>
  );
}

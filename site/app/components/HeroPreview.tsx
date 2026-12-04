"use client";

import { useEffect, useRef, useState } from "react";
import MacBook from "./MacBook";
import MenuBar from "./MenuBar";
import { PRESETS } from "../content";

// The product shot: a MacBook on a soft backdrop in the current preset's
// colours, playing the app's own render of that preset. The laptop starts
// tipped back and settles flat as it scrolls into view. The chips below
// switch presets; the new video fades in once it's actually playing.
export default function HeroPreview() {
  const [active, setActive] = useState(0); // the preset asked for
  const [shown, setShown] = useState(0); // the preset whose video is visible
  const videos = useRef<(HTMLVideoElement | null)[]>([]);
  const stage = useRef<HTMLDivElement>(null);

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

  // Play the chosen preset's video; pause the others once it's showing.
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

  const [light, mid, dark] = PRESETS[active].colors;

  return (
    <section aria-label="Drift running on a MacBook" className="px-4 sm:px-6">
      <div
        ref={stage}
        className="relative mx-auto max-w-[76rem] overflow-hidden rounded-[2rem] border border-line px-[5%] pb-[6%] pt-[7%] [--p:0]"
      >
        {/* Backdrop: the preset's colours, blurred */}
        <div aria-hidden className="absolute inset-0 bg-panel">
          <div className="absolute -left-[10%] -top-[20%] h-[80%] w-[60%] rounded-full opacity-60 blur-[90px] transition-colors duration-1000" style={{ backgroundColor: light }} />
          <div className="absolute -right-[10%] top-[10%] h-[80%] w-[60%] rounded-full opacity-70 blur-[90px] transition-colors duration-1000" style={{ backgroundColor: mid }} />
          <div className="absolute bottom-[-30%] left-[20%] h-[70%] w-[60%] rounded-full opacity-80 blur-[90px] transition-colors duration-1000" style={{ backgroundColor: dark }} />
          <div className="grain" />
        </div>

        <div
          className="relative [perspective:2200px]"
        >
          <div
            className="origin-bottom will-change-transform"
            style={{
              transform:
                "translateY(calc((1 - var(--p)) * 6%)) rotateX(calc((1 - var(--p)) * 24deg)) scale(calc(0.9 + var(--p) * 0.1))",
            }}
          >
            <MacBook>
              {PRESETS.map((preset, i) => (
                <video
                  key={preset.id}
                  ref={(el) => { videos.current[i] = el; }}
                  className="absolute inset-0 h-full w-full object-cover transition-opacity duration-700"
                  style={{ opacity: i === shown ? 1 : 0 }}
                  src={`/videos/${preset.id}.mp4`}
                  poster={`/videos/${preset.id}.jpg`}
                  muted
                  loop
                  playsInline
                  preload={i === 0 ? "auto" : "none"}
                  aria-hidden
                  tabIndex={-1}
                />
              ))}
              <div className="grain" />
              <MenuBar />
            </MacBook>
          </div>
        </div>

        {/* Preset switcher */}
        <div className="relative mt-[5%] flex flex-wrap justify-center gap-2" role="radiogroup" aria-label="Preset">
          {PRESETS.map((preset, i) => (
            <button
              key={preset.id}
              role="radio"
              aria-checked={i === active}
              onClick={() => setActive(i)}
              className={`flex items-center gap-2 rounded-full border py-1.5 pl-1.5 pr-3.5 text-[0.8125rem] backdrop-blur-md transition-colors duration-200 ${
                i === active
                  ? "border-white/40 bg-white/15 text-text"
                  : "border-white/10 bg-black/20 text-muted hover:border-white/25 hover:text-text"
              }`}
            >
              <span
                aria-hidden
                className="h-5 w-5 rounded-full ring-1 ring-white/20"
                style={{ background: `linear-gradient(135deg, ${preset.colors[0]}, ${preset.colors[1]} 55%, ${preset.colors[2]})` }}
              />
              {preset.name}
            </button>
          ))}
        </div>
      </div>
    </section>
  );
}

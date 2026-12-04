"use client";

import { useEffect, useRef } from "react";
import { PRESETS, STYLES } from "../content";

// One card per style, each playing the app's own render of it in a
// different palette. Videos only play while they're on screen.
export default function Styles() {
  const grid = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const videos = Array.from(grid.current?.querySelectorAll("video") ?? []);
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    const observer = new IntersectionObserver((entries) => {
      for (const entry of entries) {
        const video = entry.target as HTMLVideoElement;
        if (entry.isIntersecting) video.play().catch(() => {});
        else video.pause();
      }
    }, { threshold: 0.2 });
    videos.forEach((v) => observer.observe(v));
    return () => observer.disconnect();
  }, []);

  return (
    <div ref={grid} className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
      {STYLES.map((style) => {
        const preset = PRESETS.find((p) => p.id === style.preset)!;
        return (
          <figure key={style.id} className="stage overflow-hidden rounded-2xl border border-line bg-paper">
            <video
              className="aspect-[960/620] w-full object-cover"
              src={`/videos/styles/${style.id}.mp4`}
              poster={`/videos/styles/${style.id}.jpg`}
              muted
              loop
              playsInline
              preload="metadata"
              aria-label={`${style.name} in ${preset.name}`}
            />
            <figcaption className="flex items-start justify-between gap-4 px-5 py-4">
              <div>
                <div className="text-[0.9375rem] font-semibold tracking-[-0.01em] text-text">{style.name}</div>
                <div className="mt-0.5 text-sm text-muted">{style.blurb}</div>
              </div>
              <div className="mt-0.5 flex shrink-0 items-center gap-1.5 text-xs text-faint" title={`Palette: ${preset.name}`}>
                <span className="flex -space-x-1">
                  {preset.colors.map((c) => (
                    <span key={c} className="h-3 w-3 rounded-full ring-1 ring-black/40" style={{ background: c }} />
                  ))}
                </span>
                {preset.name}
              </div>
            </figcaption>
          </figure>
        );
      })}
    </div>
  );
}

"use client";

import { useState } from "react";
import { PRESETS, STYLES } from "../content";
import { Card, Tile } from "./Card";
import { PencilIcon, PointerIcon } from "./icons";

type Colors = [string, string, string];
const SLOTS = ["Light", "Mid-tone", "Dark"] as const;

// A rough CSS stand-in for the app's gradient: the dark colour as the
// ground, the mid-tone and the light colour as soft pools of light.
const preview = ([light, mid, dark]: Colors) =>
  `radial-gradient(55% 75% at 28% 34%, ${light} 0%, transparent 72%),` +
  `radial-gradient(65% 85% at 74% 62%, ${mid} 0%, transparent 74%),` +
  `linear-gradient(160deg, ${mid}, ${dark} 70%)`;

// What Lull is, at a glance: the colours (try your own), the styles, and
// the text. How it behaves is in Features.
export default function Overview() {
  const [colors, setColors] = useState<Colors>(PRESETS[0].colors);
  const blackIce = PRESETS[1];

  return (
    <div className="grid gap-4 md:grid-cols-6">
      <Card
        className="md:col-span-4 md:row-span-2"
        title="Your colours, or ours"
        body="Seven palettes built in, or name and save your own: three colours, picked by eye or by hex code. Every palette fits every style."
      >
        <div className="relative min-h-[16rem] flex-1 border-b border-line transition-[background] duration-500" style={{ background: preview(colors) }}>
          <div className="grain" />
          {/* Says it's live: the colours below are controls */}
          <div className="absolute left-5 top-5 flex items-center gap-1.5 rounded-full bg-black/25 px-3 py-1.5 text-xs font-medium text-white backdrop-blur-md">
            <PointerIcon className="size-3.5" /> Try it: pick a colour or a palette
          </div>
          <div className="absolute inset-x-0 bottom-0 flex flex-wrap items-end justify-between gap-4 p-5">
            {/* The three colours */}
            <div className="flex gap-1 rounded-full bg-black/25 p-1.5 backdrop-blur-md">
              {SLOTS.map((label, i) => (
                <label key={label} className="group flex items-center gap-2 rounded-full py-1.5 pl-1.5 pr-2.5 text-white ring-1 ring-inset ring-white/15 transition-colors hover:bg-white/15 hover:ring-white/30">
                  <span className="relative h-6 w-6 overflow-hidden rounded-full ring-2 ring-white/70" style={{ background: colors[i] }}>
                    <input
                      type="color"
                      value={colors[i]}
                      onChange={(e) => setColors((c) => c.map((v, j) => (j === i ? e.target.value : v)) as Colors)}
                      className="absolute inset-0 h-full w-full opacity-0"
                      aria-label={`${label} colour`}
                    />
                  </span>
                  <span className="text-left leading-tight">
                    <span className="block text-[0.6875rem] text-white/70">{label}</span>
                    <span className="block font-mono text-xs uppercase">{colors[i]}</span>
                  </span>
                  <PencilIcon className="size-3 text-white/60 transition-colors group-hover:text-white" />
                </label>
              ))}
            </div>
            {/* Start from a palette */}
            <div className="flex gap-1.5 rounded-full bg-black/25 p-1.5 backdrop-blur-md" role="group" aria-label="Start from a palette">
              {PRESETS.map((p) => (
                <button
                  key={p.id}
                  type="button"
                  onClick={() => setColors(p.colors)}
                  title={p.name}
                  aria-label={p.name}
                  className="h-6 w-6 rounded-full ring-1 ring-white/30 transition-transform hover:scale-110"
                  style={{ background: `linear-gradient(135deg, ${p.colors[0]}, ${p.colors[1]} 55%, ${p.colors[2]})` }}
                />
              ))}
            </div>
          </div>
        </div>
      </Card>

      <Card
        className="md:col-span-2"
        title="Six styles"
        body="From a grainy gradient to a glowing orb. Switch any time; the colours come with you."
      >
        <ul className="grid grid-cols-2 gap-x-4 gap-y-2.5 border-b border-line px-6 py-5 text-sm text-muted">
          {STYLES.map((s) => {
            const p = PRESETS.find((x) => x.id === s.preset)!;
            return (
              <li key={s.id} className="flex items-center gap-2">
                <span aria-hidden className="h-2.5 w-2.5 rounded-full" style={{ background: `linear-gradient(135deg, ${p.colors[0]}, ${p.colors[1]})` }} />
                {s.name}
              </li>
            );
          })}
        </ul>
      </Card>

      <Card
        className="md:col-span-2"
        title="Words, if you want them"
        body="Up to three lines in the middle of the screen, in one of nine fonts. Drawn once, so it costs nothing."
      >
        <Tile colors={blackIce.colors} angle={160} className="flex h-[8.5rem] items-center justify-center border-b border-line">
          <div className="relative text-center font-bebas text-[1.9rem] leading-[0.92] text-white/90 drop-shadow-[0_4px_12px_rgb(0_0_0/0.3)]">
            WORK<br />WORK<br />WORK
          </div>
        </Tile>
      </Card>
    </div>
  );
}

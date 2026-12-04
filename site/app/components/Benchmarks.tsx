"use client";

import { useEffect, useRef, useState } from "react";
import { COST, STYLE_COST } from "../content";

// What Lull costs to run, animated in when it scrolls into view: the CPU
// figures count up and the GPU bars grow from the baseline, one style
// after another. With reduced motion, everything simply appears.

/** Bars are scaled to this, a little over the slowest style. */
const SCALE_MS = 4;
const SERIES = [
  { key: "retina", label: "MacBook Retina, 2560 × 1600", bar: "bg-text" },
  { key: "ultrawide", label: "Ultrawide, 3440 × 1440", bar: "bg-faint/70" },
] as const;
const EASE = "cubic-bezier(0.22, 1, 0.36, 1)";

/** A percentage that counts up from zero once `run` turns true. */
function CountUp({ value, run, duration = 1100 }: { value: string; run: boolean; duration?: number }) {
  const target = parseFloat(value);
  const [shown, setShown] = useState(0);

  useEffect(() => {
    if (!run) return;
    let frame = 0;
    const start = performance.now();
    const instant = matchMedia("(prefers-reduced-motion: reduce)").matches;
    const step = (now: number) => {
      const t = instant ? 1 : Math.min((now - start) / duration, 1);
      setShown(target * (1 - Math.pow(1 - t, 3)));
      if (t < 1) frame = requestAnimationFrame(step);
    };
    frame = requestAnimationFrame(step);
    return () => cancelAnimationFrame(frame);
  }, [run, target, duration]);

  return (
    <>
      <span className="sr-only">{value}</span>
      <span aria-hidden className="tabular-nums">{target === 0 ? "0" : shown.toFixed(1)}%</span>
    </>
  );
}

export default function Benchmarks({ title, body }: { title: string; body: string }) {
  const box = useRef<HTMLDivElement>(null);
  const [run, setRun] = useState(false);

  useEffect(() => {
    const el = box.current;
    if (!el) return;
    // Starts once the panel reaches the middle band of the screen, so it
    // plays when you're actually looking at Features, not as it peeks in.
    const io = new IntersectionObserver(([entry]) => {
      if (!entry.isIntersecting) return;
      setRun(true);
      io.disconnect();
    }, { rootMargin: "-35% 0px -35% 0px" });
    io.observe(el);
    return () => io.disconnect();
  }, []);

  const [headline, ...rest] = COST;

  return (
    <div ref={box} className="grid flex-1 lg:grid-cols-[minmax(0,0.85fr)_minmax(0,1.4fr)]">
      {/* What it is, and the CPU it takes */}
      <div className="flex flex-col justify-between gap-6 border-b border-line p-6 short:gap-4 short:p-5 lg:border-b-0 lg:border-r">
        <div>
          <h3 className="text-[1.0625rem] font-semibold tracking-[-0.01em]">{title}</h3>
          <p className="mt-1.5 text-[0.9375rem] leading-relaxed text-muted short:text-sm">{body}</p>
        </div>
        <div>
          <div className="flex items-baseline gap-3">
            <div className="font-serif text-[3.75rem] leading-none short:text-[3rem] tracking-[-0.03em]">
              <CountUp value={headline.cpu} run={run} />
            </div>
            <div className="whitespace-nowrap text-sm text-muted">CPU · 30 fps</div>
          </div>
          <dl className="mt-5 short:mt-3 grid grid-cols-3 gap-4">
            {rest.map((row, i) => (
              <div key={row.label}>
                <dd className="font-serif text-[1.5rem] leading-none tracking-[-0.02em]">
                  <CountUp value={row.cpu} run={run} duration={900 + i * 150} />
                </dd>
                <dt className="mt-1.5 text-xs leading-snug text-faint">{row.label}</dt>
              </div>
            ))}
          </dl>
        </div>
      </div>

      {/* GPU time per frame, per style */}
      <figure className="flex flex-col p-6 short:p-5">
        <figcaption className="flex flex-wrap items-baseline justify-between gap-x-6 gap-y-2">
          <span className="text-xs font-medium uppercase tracking-[0.16em] text-faint">GPU time per frame</span>
          <span className="flex flex-wrap gap-x-4 gap-y-1 text-xs text-muted">
            {SERIES.map((s) => (
              <span key={s.key} className="flex items-center gap-1.5">
                <span className={`h-2 w-3 rounded-[2px] ${s.bar}`} />
                {s.label}
              </span>
            ))}
          </span>
        </figcaption>

        <div aria-hidden className="mt-5 flex flex-1 flex-col justify-between gap-3 short:mt-3 short:gap-2">
          {STYLE_COST.map((row, i) => (
            <div key={row.style} className="grid grid-cols-[6rem_1fr] items-center gap-4">
              <div className="text-sm text-text">{row.style}</div>
              <div className="flex flex-col gap-[2px]">
                {SERIES.map((s, j) => {
                  const delay = 150 + i * 90 + j * 60;
                  return (
                    <div key={s.key} className="group flex items-center gap-2" title={`${row.style}, ${s.label}: ${row[s.key]} ms`}>
                      <div
                        className={`h-[7px] rounded-r-[4px] transition-[width,opacity] group-hover:opacity-80 motion-reduce:transition-none ${s.bar}`}
                        style={{
                          width: run ? `${(row[s.key] / SCALE_MS) * 78}%` : "0%",
                          transitionDuration: "900ms",
                          transitionTimingFunction: EASE,
                          transitionDelay: `${delay}ms`,
                        }}
                      />
                      <span
                        className="whitespace-nowrap font-mono text-[0.6875rem] tabular-nums text-muted transition-opacity duration-500 motion-reduce:transition-none"
                        style={{ opacity: run ? 1 : 0, transitionDelay: `${delay + 500}ms` }}
                      >
                        {row[s.key].toFixed(1)} ms
                      </span>
                    </div>
                  );
                })}
              </div>
            </div>
          ))}
        </div>
        <p className="mt-5 text-xs leading-relaxed text-faint short:mt-3">
          Measured on an M1.
        </p>

        {/* The same numbers, for screen readers */}
        <table className="sr-only">
          <caption>GPU time per frame, in milliseconds</caption>
          <thead>
            <tr><th>Style</th>{SERIES.map((s) => <th key={s.key}>{s.label}</th>)}</tr>
          </thead>
          <tbody>
            {STYLE_COST.map((row) => (
              <tr key={row.style}><th>{row.style}</th>{SERIES.map((s) => <td key={s.key}>{row[s.key]}</td>)}</tr>
            ))}
          </tbody>
        </table>
      </figure>
    </div>
  );
}

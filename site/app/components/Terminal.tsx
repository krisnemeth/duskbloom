"use client";

import { useEffect, useRef, useState } from "react";
import { INSTALL } from "../content";

const OUTPUT = [
  { text: "Downloading Drift…", tone: "text-faint" },
  { text: "✓ Installed to /Applications/Drift.app. Look for the drop icon in your menu bar.", tone: "text-[#9ee6b8]" },
];

// A Terminal window with the install command. When it scrolls into view
// the command types itself out and the installer's real output follows.
export default function Terminal() {
  const box = useRef<HTMLDivElement>(null);
  const [typed, setTyped] = useState(0);
  const [lines, setLines] = useState(0);
  const [copied, setCopied] = useState(false);

  useEffect(() => {
    const el = box.current;
    if (!el) return;
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      setTyped(INSTALL.length);
      setLines(OUTPUT.length);
      return;
    }
    const timers: number[] = [];
    const io = new IntersectionObserver(([entry]) => {
      if (!entry.isIntersecting) return;
      io.disconnect();
      const step = 14;
      for (let i = 1; i <= INSTALL.length; i++) timers.push(window.setTimeout(() => setTyped(i), 300 + i * step));
      const done = 300 + INSTALL.length * step;
      timers.push(window.setTimeout(() => setLines(1), done + 450));
      timers.push(window.setTimeout(() => setLines(2), done + 1500));
    }, { threshold: 0.6 });
    io.observe(el);
    return () => { io.disconnect(); timers.forEach(clearTimeout); };
  }, []);

  const copy = async () => {
    await navigator.clipboard.writeText(INSTALL);
    setCopied(true);
    setTimeout(() => setCopied(false), 1800);
  };

  const finished = typed === INSTALL.length;

  return (
    <div ref={box} className="overflow-hidden rounded-2xl border border-line bg-[#0e0d13] shadow-[0_40px_80px_-30px_rgb(0_0_0/0.9)]">
      {/* Title bar */}
      <div className="relative flex h-10 items-center border-b border-line bg-white/[0.03] px-4">
        <div className="flex gap-2" aria-hidden>
          <span className="h-3 w-3 rounded-full bg-[#ff5f57]" />
          <span className="h-3 w-3 rounded-full bg-[#febc2e]" />
          <span className="h-3 w-3 rounded-full bg-[#28c840]" />
        </div>
        <div className="absolute inset-x-0 text-center text-xs text-faint">zsh · ~</div>
        <button
          onClick={copy}
          className="relative ml-auto rounded-md border border-line px-2.5 py-1 font-mono text-xs text-muted transition-colors hover:border-white/25 hover:text-text"
        >
          {copied ? "Copied ✓" : "Copy"}
        </button>
      </div>
      {/* Session */}
      <div className="px-5 py-5 font-mono text-[0.8125rem] leading-relaxed sm:text-sm">
        <p className="break-all">
          <span className="select-none text-[#b79cff]">~ ❯ </span>
          <span className="sr-only">{INSTALL}</span>
          <span aria-hidden>
            {INSTALL.slice(0, typed)}
            {!finished && <span className="ml-px inline-block h-[1.1em] w-[0.55em] translate-y-[0.2em] animate-pulse bg-text/80" />}
          </span>
        </p>
        {OUTPUT.slice(0, lines).map((line) => (
          <p key={line.text} className={line.tone} aria-hidden>{line.text}</p>
        ))}
        {lines === OUTPUT.length && (
          <p aria-hidden>
            <span className="text-[#b79cff]">~ ❯ </span>
            <span className="inline-block h-[1.1em] w-[0.55em] translate-y-[0.2em] animate-pulse bg-text/80" />
          </p>
        )}
      </div>
    </div>
  );
}

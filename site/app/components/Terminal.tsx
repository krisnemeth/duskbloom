"use client";

import { useEffect, useRef, useState } from "react";
import { INSTALL } from "../content";

const OUTPUT = [
  { text: "Downloading Lull…", tone: "text-faint" },
  { text: "✓ Installed to /Applications/Lull.app. Look for its icon in your menu bar.", tone: "text-[#9ee6b8]" },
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
      // Show it all at once, after this render
      const id = window.setTimeout(() => { setTyped(INSTALL.length); setLines(OUTPUT.length); }, 0);
      return () => window.clearTimeout(id);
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
    <div ref={box} className="stage flex flex-col overflow-hidden rounded-2xl shadow-[0_40px_80px_-30px_rgb(13_14_16/0.45)]">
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
          className="relative ml-auto rounded-full border border-line px-3 py-1 font-mono text-xs text-muted transition-colors hover:border-white/30 hover:text-text"
        >
          {copied ? "Copied ✓" : "Copy"}
        </button>
      </div>
      {/* Session. The finished session is laid out invisibly underneath,
          so the window keeps its final height while the demo types. */}
      <div className="grid px-5 py-5 font-mono text-[0.8125rem] leading-relaxed sm:text-sm">
        <div className="invisible col-start-1 row-start-1" aria-hidden>
          <p className="break-all">~ ❯ {INSTALL}</p>
          {OUTPUT.map((line) => <p key={line.text}>{line.text}</p>)}
          <p>~ ❯ <span className="inline-block h-[1.1em] w-[0.55em]" /></p>
        </div>
        <div className="col-start-1 row-start-1">
        <p className="break-all">
          <span className="select-none text-faint">~ ❯ </span>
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
            <span className="text-faint">~ ❯ </span>
            <span className="inline-block h-[1.1em] w-[0.55em] translate-y-[0.2em] animate-pulse bg-text/80" />
          </p>
        )}
        </div>
      </div>
    </div>
  );
}

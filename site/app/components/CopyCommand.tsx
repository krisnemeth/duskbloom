"use client";

import { useRef, useState } from "react";
import { INSTALL, LINUX_INSTALL_LINE } from "../content";
import { usePlatform } from "../lib/platform";

// The install command, ready to copy: the hero's one call to action. On
// Linux it's Lull for GNOME's.
export default function CopyCommand() {
  const command = usePlatform() === "linux" ? LINUX_INSTALL_LINE : INSTALL;
  const [copied, setCopied] = useState(false);
  const timer = useRef<number>(0);

  const copy = async () => {
    try {
      await navigator.clipboard.writeText(command);
    } catch {
      return; // no clipboard access; the command is still selectable
    }
    setCopied(true);
    window.clearTimeout(timer.current);
    timer.current = window.setTimeout(() => setCopied(false), 1800);
  };

  return (
    <div className="mx-auto flex w-full max-w-[calc(49rem+16px)] items-center gap-3 rounded-full border border-line bg-panel py-2 pl-5 pr-2 text-left shadow-[0_1px_2px_rgb(13_14_16/0.05),0_8px_24px_-12px_rgb(13_14_16/0.12)]">
      <span aria-hidden className="select-none font-mono text-sm text-faint">$</span>
      <code className="min-w-0 flex-1 select-all overflow-x-auto whitespace-nowrap py-1 font-mono text-[0.8125rem] text-text [scrollbar-width:none]">
        {command}
      </code>
      <button
        type="button"
        onClick={copy}
        className="flex shrink-0 items-center gap-1.5 rounded-full bg-ink px-4 py-2 text-[0.8125rem] font-semibold text-paper transition-transform active:scale-[0.97]"
      >
        {copied ? (
          <svg viewBox="0 0 16 16" className="h-3.5 w-3.5" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden>
            <path d="m3.5 8.5 3 3 6-7" />
          </svg>
        ) : (
          <svg viewBox="0 0 16 16" className="h-3.5 w-3.5" fill="none" stroke="currentColor" strokeWidth="1.5" aria-hidden>
            <rect x="5.25" y="5.25" width="8" height="8" rx="1.75" />
            <path d="M10.75 5.25V4a1.75 1.75 0 0 0-1.75-1.75H4A1.75 1.75 0 0 0 2.25 4v5c0 .97.78 1.75 1.75 1.75h1.25" />
          </svg>
        )}
        <span aria-live="polite">{copied ? "Copied" : "Copy"}</span>
      </button>
    </div>
  );
}

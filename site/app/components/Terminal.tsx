"use client";

import { useEffect, useRef, useState } from "react";
import { INSTALL, LINUX_INSTALL, LINUX_INSTALL_LINE, LINUX_UUID } from "../content";

type Line = { text: string; tone?: string; delay: number };
type Entry = { cmd: string; cwd?: string; out: Line[] };
type Session = { id: "mac" | "ubuntu"; title: string; entries: Entry[]; copy: string };

// The two installs the window takes turns showing, with the installers'
// real output.
const SESSIONS: Session[] = [
  {
    id: "mac",
    title: "macOS Terminal",
    copy: INSTALL,
    entries: [
      {
        cmd: INSTALL,
        out: [
          { text: "Downloading Lull…", tone: "text-faint", delay: 450 },
          { text: "✓ Installed to /Applications/Lull.app. Look for its icon in your menu bar.", tone: "text-[#9ee6b8]", delay: 1050 },
        ],
      },
    ],
  },
  {
    id: "ubuntu",
    title: "Ubuntu Terminal",
    copy: LINUX_INSTALL_LINE,
    entries: [
      { cmd: LINUX_INSTALL[0], cwd: "~", out: [{ text: "Cloning into 'lull-gnome'...", delay: 700 }] },
      { cmd: LINUX_INSTALL[1], cwd: "~", out: [] },
      {
        cmd: LINUX_INSTALL[2],
        cwd: "~/lull-gnome",
        out: [
          { text: "Lull is installed. Log out and back in, then run:", delay: 900 },
          { text: `  gnome-extensions enable ${LINUX_UUID}`, delay: 120 },
        ],
      },
    ],
  },
];

const FINAL_CWD = "~/lull-gnome";
const TYPE_MS = 14;
const HOLD_MS = 4200; // how long a finished session stays up

type State = { session: number; entry: number; typed: number; shown: number };

function Prompt({ id, cwd = "~" }: { id: Session["id"]; cwd?: string }) {
  if (id === "mac") return <span className="select-none text-faint">~ ❯ </span>;
  return (
    <span className="select-none">
      <span className="font-bold text-[#8ae234]">you@ubuntu</span>:<span className="font-bold text-[#729fcf]">{cwd}</span>$ </span>
  );
}

const Cursor = ({ id }: { id: Session["id"] }) => (
  <span
    className={`ml-px inline-block h-[1.1em] w-[0.55em] translate-y-[0.2em] ${id === "mac" ? "animate-pulse bg-text/80" : "bg-[#eeeeec]"}`}
  />
);

// The whole of a session, finished: laid out invisibly under the live one,
// so the window keeps its final height while the demo types.
function Finished({ session }: { session: Session }) {
  return (
    <div className="invisible col-start-1 row-start-1" aria-hidden>
      {session.entries.map((e) => (
        <div key={e.cmd}>
          <p className="break-all"><Prompt id={session.id} cwd={e.cwd} />{e.cmd}</p>
          {e.out.map((l) => <p key={l.text} className="break-words">{l.text}</p>)}
        </div>
      ))}
      <p><Prompt id={session.id} cwd={FINAL_CWD} /><span className="inline-block h-[1.1em] w-[0.55em]" /></p>
    </div>
  );
}

function MacBar({ title, copyButton }: { title: string; copyButton: React.ReactNode }) {
  return (
    <div className="relative flex h-10 shrink-0 items-center border-b border-line bg-white/[0.03] px-4">
      <div className="flex gap-2" aria-hidden>
        <span className="h-3 w-3 rounded-full bg-[#ff5f57]" />
        <span className="h-3 w-3 rounded-full bg-[#febc2e]" />
        <span className="h-3 w-3 rounded-full bg-[#28c840]" />
      </div>
      <div className="absolute inset-x-0 text-center text-xs text-faint">{title}</div>
      <div className="relative ml-auto">{copyButton}</div>
    </div>
  );
}

// GNOME Terminal's header bar, as Ubuntu draws it: title in the middle,
// round window buttons on the right with an orange close.
function UbuntuBar({ title, copyButton }: { title: string; copyButton: React.ReactNode }) {
  return (
    <div className="relative flex h-10 shrink-0 items-center bg-[#2c2c2c] px-3">
      <div className="relative">{copyButton}</div>
      <div className="absolute inset-x-0 text-center text-xs font-semibold text-[#eeeeec]">{title}</div>
      <div className="relative ml-auto flex items-center gap-2.5" aria-hidden>
        <span className="flex size-[18px] items-center justify-center rounded-full bg-white/10">
          <span className="h-px w-2 bg-[#eeeeec]" />
        </span>
        <span className="flex size-[18px] items-center justify-center rounded-full bg-white/10">
          <span className="size-2 border border-[#eeeeec]" />
        </span>
        <span className="flex size-[18px] items-center justify-center rounded-full bg-[#e95420] text-[11px] leading-none text-white">×</span>
      </div>
    </div>
  );
}

// A terminal window that takes turns installing Lull on a Mac and on
// Ubuntu, restyling itself for each. It plays while it's on screen.
export default function Terminal() {
  const box = useRef<HTMLDivElement>(null);
  const [state, setState] = useState<State>({ session: 0, entry: 0, typed: 0, shown: 0 });
  const [copied, setCopied] = useState(false);

  useEffect(() => {
    const el = box.current;
    if (!el) return;
    const reduced = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    let timers: number[] = [];
    let session = 0;
    const stop = () => { timers.forEach(clearTimeout); timers = []; };

    // Queues one session's typing and output, then the next session.
    const play = () => {
      stop();
      const s = SESSIONS[session];
      let t = 300;
      const at = (ms: number, next: Partial<State>) => {
        const index = session;
        timers.push(window.setTimeout(() => setState((prev) => ({ ...prev, ...next, session: index })), ms));
      };
      at(0, { entry: 0, typed: 0, shown: 0 });
      s.entries.forEach((e, entry) => {
        if (reduced) {
          at(0, { entry, typed: e.cmd.length, shown: e.out.length });
          return;
        }
        for (let i = 1; i <= e.cmd.length; i++) at(t + i * TYPE_MS, { entry, typed: i, shown: 0 });
        t += e.cmd.length * TYPE_MS;
        e.out.forEach((l, i) => { t += l.delay; at(t, { entry, typed: e.cmd.length, shown: i + 1 }); });
        t += 500;
      });
      at(reduced ? 0 : t, { entry: s.entries.length, typed: 0, shown: 0 });
      timers.push(window.setTimeout(() => {
        session = (session + 1) % SESSIONS.length;
        play();
      }, (reduced ? 0 : t) + HOLD_MS + (reduced ? 2000 : 0)));
    };

    // Runs only while the window is on screen; coming back starts the
    // current session again.
    const io = new IntersectionObserver(([entry]) => {
      if (entry.isIntersecting) play();
      else stop();
    }, { threshold: 0.5 });
    io.observe(el);
    return () => { io.disconnect(); stop(); };
  }, []);

  const s = SESSIONS[state.session];
  const mac = s.id === "mac";
  const done = state.entry >= s.entries.length;

  const copy = async () => {
    try {
      await navigator.clipboard.writeText(s.copy);
    } catch {
      return;
    }
    setCopied(true);
    setTimeout(() => setCopied(false), 1800);
  };

  const copyButton = (
    <button
      onClick={copy}
      className={
        mac
          ? "rounded-full border border-line px-3 py-1 font-mono text-xs text-muted transition-colors hover:border-white/30 hover:text-text"
          : "rounded-md bg-white/10 px-2.5 py-1 text-xs font-medium text-[#eeeeec] transition-colors hover:bg-white/15"
      }
    >
      {copied ? "Copied ✓" : "Copy"}
    </button>
  );

  return (
    <div
      ref={box}
      className={`stage flex flex-col overflow-hidden shadow-[0_40px_80px_-30px_rgb(13_14_16/0.45)] transition-[border-radius,background-color] duration-500 ${
        mac ? "rounded-2xl" : "rounded-xl !bg-[#300a24]"
      }`}
    >
      {mac ? <MacBar title={s.title} copyButton={copyButton} /> : <UbuntuBar title={s.title} copyButton={copyButton} />}
      <div className="sr-only">
        {SESSIONS.map((other) => <p key={other.id}>{other.title}: {other.entries.map((e) => e.cmd).join(", then ")}</p>)}
      </div>
      <div
        key={s.id}
        aria-hidden
        className={`grid animate-[terminal-in_0.4s_ease-out] px-5 py-5 font-mono text-[0.8125rem] leading-relaxed sm:text-sm ${mac ? "" : "text-[#eeeeec]"}`}
      >
        {SESSIONS.map((other) => <Finished key={other.id} session={other} />)}
        <div className="col-start-1 row-start-1">
          {s.entries.slice(0, Math.min(state.entry + 1, s.entries.length)).map((e, i) => {
            const current = i === state.entry;
            const shown = current ? state.shown : e.out.length;
            return (
              <div key={e.cmd}>
                <p className="break-all">
                  <Prompt id={s.id} cwd={e.cwd} />
                  {current ? e.cmd.slice(0, state.typed) : e.cmd}
                  {current && <Cursor id={s.id} />}
                </p>
                {e.out.slice(0, shown).map((l) => (
                  <p key={l.text} className={`whitespace-pre-wrap break-words ${l.tone ?? ""}`}>{l.text}</p>
                ))}
              </div>
            );
          })}
          {done && (
            <p>
              <Prompt id={s.id} cwd={mac ? "~" : FINAL_CWD} />
              <Cursor id={s.id} />
            </p>
          )}
        </div>
      </div>
    </div>
  );
}

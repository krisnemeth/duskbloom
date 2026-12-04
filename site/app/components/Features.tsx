import { PRESETS } from "../content";
import Benchmarks from "./Benchmarks";
import { Tile } from "./Card";

// How Lull behaves, by weight: what it costs gets the big tile, the
// things people choose it for get medium ones, and the details that
// still matter get small ones. (What it looks like is in Overview.)
//
// From tablets up the grid fills the height it's given (see page.tsx):
// the benchmarks take the left two thirds, the medium tiles stack beside
// them and share that height, and the small tiles run along the bottom.

const PANEL = "flex flex-col overflow-hidden rounded-2xl border border-line bg-panel shadow-[0_1px_2px_rgb(13_14_16/0.04)]";

/** A medium tile: a picture that flexes with the height, then words. */
function Feature({ title, body, children }: { title: string; body: string; children: React.ReactNode }) {
  return (
    <div className={`${PANEL} md:flex-1`}>
      <div className="flex min-h-[9rem] flex-1 items-center justify-center overflow-hidden border-b border-line bg-paper px-6 py-4 md:min-h-0 short:py-2">
        {children}
      </div>
      <div className="p-5 short:px-5 short:py-4">
        <h3 className="text-[1.0625rem] font-semibold tracking-[-0.01em]">{title}</h3>
        <p className="mt-1 text-[0.9375rem] leading-relaxed text-muted short:text-sm">{body}</p>
      </div>
    </div>
  );
}

/** A small tile: an icon beside a title and a line. */
function Detail({ icon, title, body }: { icon: React.ReactNode; title: string; body: string }) {
  return (
    <div className={`${PANEL} flex-row gap-4 p-5 short:py-4 md:col-span-4`}>
      <div className="flex size-9 shrink-0 items-center justify-center rounded-xl border border-line text-muted">{icon}</div>
      <div>
        <h3 className="font-semibold tracking-[-0.01em]">{title}</h3>
        <p className="mt-1 text-sm leading-relaxed text-muted">{body}</p>
      </div>
    </div>
  );
}

const icon = (d: React.ReactNode) => (
  <svg viewBox="0 0 24 24" className="size-[1.125rem]" fill="none" stroke="currentColor" strokeWidth="1.75" strokeLinecap="round" strokeLinejoin="round" aria-hidden>
    {d}
  </svg>
);

export default function Features() {
  const [wisteria, blackIce, maple, lagoon] = PRESETS;
  return (
    <div className="grid gap-4 md:min-h-0 md:flex-1 md:grid-cols-12 md:grid-rows-[minmax(0,1fr)_auto]">
      {/* Large: what it costs */}
      <div className={`${PANEL} md:col-span-8`}>
        <Benchmarks
          title="Native, and nearly free to run"
          body="Swift and Metal. Each display draws only the frames it needs, and Lull stops completely when the desktop is covered, locked or asleep."
        />
      </div>

      {/* Medium: what people pick it for */}
      <div className="flex flex-col gap-4 md:col-span-4 md:min-h-0">
      <Feature
        title="Every display, your way"
        body="A different pattern on each screen, the same on each, or one flowing across all of them."
      >
        <div className="grid w-full max-w-[26rem] grid-cols-3 gap-4 short:max-w-[18rem]">
          {[
            { label: "Different", tiles: [wisteria.colors, maple.colors] as const },
            { label: "Same", tiles: [lagoon.colors, lagoon.colors] as const },
            { label: "Across", tiles: null },
          ].map((mode) => (
            <div key={mode.label} className="text-center">
              <div className="flex items-end justify-center gap-1">
                {mode.tiles ? (
                  <>
                    <Tile colors={mode.tiles[0]} className="aspect-[16/10] w-[48%] rounded-[4px]" />
                    <Tile colors={mode.tiles[1]} className="aspect-[16/10] w-[40%] rounded-[4px]" />
                  </>
                ) : (
                  <div className="relative flex w-[92%] gap-1">
                    <Tile colors={blackIce.colors} angle={90} className="aspect-[16/10] w-[52%] rounded-[4px]" />
                    <div className="aspect-[16/10] w-[44%] rounded-[4px]" style={{ background: `linear-gradient(90deg, ${blackIce.colors[1]}, ${blackIce.colors[2]})` }} />
                  </div>
                )}
              </div>
              <div className="mt-2.5 text-xs text-faint">{mode.label}</div>
            </div>
          ))}
        </div>
      </Feature>

      <Feature
        title="Looks after itself"
        body="Opens at login if you like and pauses on battery if you ask. Or pause it yourself, any time."
      >
        {/* A slice of Lull's menu */}
        <div className="w-full max-w-[16rem] rounded-xl border border-line bg-panel p-1.5 text-[0.8125rem] short:p-1 short:text-xs shadow-[0_8px_24px_-12px_rgb(13_14_16/0.25)]">
          {[
            { label: "Pause Animation", on: false },
            { label: "Pause on Battery Power", on: true },
            { label: "Open at Login", on: true },
          ].map((item) => (
            <div key={item.label} className="flex items-center gap-2 rounded-md px-2 py-1 text-text short:py-0.5">
              <span className="w-3 text-center text-muted">{item.on ? "✓" : ""}</span>
              {item.label}
            </div>
          ))}
        </div>
      </Feature>
      </div>

      {/* Small: details that still matter */}
      <Detail
        icon={icon(<><rect x="3" y="4" width="18" height="12" rx="2" /><path d="M8 20h8M12 16v4" /></>)}
        title="Sharp on any screen"
        body="Renders at each panel's real resolution, Retina to ultrawide."
      />
      <Detail
        icon={icon(<><rect x="5" y="11" width="14" height="10" rx="2" /><path d="M8 11V7a4 4 0 0 1 8 0v4" /></>)}
        title="Matches your lock screen"
        body="Mission Control and the lock screen show a still of Lull's."
      />
      <Detail
        icon={icon(<><rect x="3" y="3" width="18" height="18" rx="2" /><circle cx="9" cy="9" r="2" /><path d="m21 15-3.1-3.1a2 2 0 0 0-2.8 0L6 21" /></>)}
        title="Keep any frame"
        body="Save the wallpaper, text included, as a full-resolution PNG."
      />
    </div>
  );
}

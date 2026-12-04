import { COST, PRESETS } from "../content";

// The feature grid. Each card has a small visual made from the same
// palettes and fonts as the app, so nothing here is a stock illustration.

function Card({ title, body, children, className = "" }: {
  title: string; body: string; children?: React.ReactNode; className?: string;
}) {
  return (
    <div className={`flex flex-col overflow-hidden rounded-2xl border border-line bg-panel shadow-[0_1px_2px_rgb(13_14_16/0.04)] ${className}`}>
      {children && <div className="relative flex flex-1 flex-col">{children}</div>}
      <div className="p-6">
        <h3 className="text-[1.0625rem] font-semibold tracking-[-0.01em]">{title}</h3>
        <p className="mt-1.5 text-[0.9375rem] leading-relaxed text-muted">{body}</p>
      </div>
    </div>
  );
}

const gradient = (c: [string, string, string], angle = 135) =>
  `linear-gradient(${angle}deg, ${c[0]}, ${c[1]} 50%, ${c[2]})`;

function Tile({ colors, className = "", angle, children }: {
  colors: [string, string, string]; className?: string; angle?: number; children?: React.ReactNode;
}) {
  return (
    <div className={`relative overflow-hidden ${className}`} style={{ background: gradient(colors, angle) }}>
      <div className="grain" />
      {children}
    </div>
  );
}

export default function Features() {
  const [wisteria, blackIce, maple, lagoon] = PRESETS;
  return (
    <div className="grid gap-4 md:grid-cols-6">
      {/* Light */}
      <Card
        className="md:col-span-4"
        title="Native, and nearly free to run"
        body="Written in Swift with a Metal shader. Each display draws only the frames it needs, at 30 fps, and Lull stops completely when the desktop is covered, the screen is locked or asleep, or the screensaver is on."
      >
        <div className="grid grid-cols-3 border-b border-line">
          {COST.map((row) => (
            <div key={row.label} className="border-r border-line px-6 py-6 last:border-r-0">
              <div className="font-serif text-[2.75rem] leading-none tracking-[-0.02em]">{row.cpu}</div>
              <div className="mt-2 text-xs text-faint">CPU · {row.label}</div>
            </div>
          ))}
        </div>
      </Card>

      {/* Presets */}
      <Card
        className="md:col-span-2"
        title="Seven palettes, and a seasonal one"
        body="For every style. Pick one, or let Seasonal follow the calendar. Switching fades smoothly into the new colours."
      >
        <div className="grid grid-cols-7 border-b border-line">
          {PRESETS.map((p) => (
            <Tile key={p.id} colors={p.colors} angle={180} className="aspect-[1/2.2]" />
          ))}
        </div>
      </Card>

      {/* Displays */}
      <Card
        className="md:col-span-3"
        title="Every display, your way"
        body="A different pattern on each screen, the same on each, or one pattern flowing across all of them as a single canvas."
      >
        <div className="grid flex-1 grid-cols-3 content-center gap-4 border-b border-line bg-paper px-6 py-7">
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
              <div className="mt-3 text-xs text-faint">{mode.label}</div>
            </div>
          ))}
        </div>
      </Card>

      {/* Text */}
      <Card
        className="md:col-span-3"
        title="Words, if you want them"
        body="Up to three lines in the middle of the screen, in a square or a wide box, set in one of nine fonts. It's drawn once, so it costs nothing to keep."
      >
        <Tile colors={blackIce.colors} angle={160} className="flex h-[11.5rem] items-center justify-center border-b border-line">
          <div className="relative text-center font-bebas text-[2.6rem] leading-[0.92] text-white/90 drop-shadow-[0_4px_12px_rgb(0_0_0/0.3)]">
            WORK<br />WORK<br />WORK
          </div>
        </Tile>
      </Card>

      <Card
        className="md:col-span-2"
        title="Sharp on any screen"
        body="Each display renders at its panel's real resolution, from a 14-inch Retina to a 3440 × 1440 ultrawide."
      />
      <Card
        className="md:col-span-2"
        title="Matches your lock screen"
        body="Lull keeps the macOS wallpaper set to a still of its own, so Mission Control and the lock screen fit. Turn it off and yours comes back."
      />
      <Card
        className="md:col-span-2"
        title="Keep any frame"
        body="Save the wallpaper as it looks right now, text included, as a PNG at your display's full resolution."
      />
    </div>
  );
}

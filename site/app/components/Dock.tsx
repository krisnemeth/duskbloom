// The Dock as it comes on a new Mac (macOS 26), along the bottom of the
// screen. Icons are the system's own, exported at 128 px to /public/dock.
// Sizes are in cqw of the screen: a 48 pt Dock on a 1728 pt display.
const APPS = [
  "finder", "apps", "safari", "messages", "mail", "maps", "photos", "facetime",
  "calendar", "contacts", "reminders", "notes", "music", "tv", "app-store", "settings",
];
const STACKS = ["downloads", "trash"];

function Icon({ name, running = false }: { name: string; running?: boolean }) {
  return (
    <div className="relative">
      {/* eslint-disable-next-line @next/next/no-img-element -- tiny fixed-size icons */}
      <img src={`/dock/${name}.png`} alt="" draggable={false} className="block h-[2.8cqw] w-[2.8cqw]" />
      {running && (
        <span className="absolute -bottom-[0.28cqw] left-1/2 h-[0.2cqw] w-[0.2cqw] -translate-x-1/2 rounded-full bg-white/85" />
      )}
    </div>
  );
}

export default function Dock() {
  return (
    <div aria-hidden className="absolute inset-x-0 bottom-[0.3cqw] z-10 flex justify-center">
      <div
        className="flex items-center gap-[0.12cqw] rounded-[1.35cqw] border border-white/30 bg-white/15 px-[0.3cqw] py-[0.3cqw] backdrop-blur-[1.4cqw] backdrop-saturate-[1.6]"
        style={{ boxShadow: "0 0.4cqw 1.4cqw rgb(0 0 0 / 0.22), inset 0 0.05cqw 0 rgb(255 255 255 / 0.35)" }}
      >
        {APPS.map((name) => <Icon key={name} name={name} running={name === "finder"} />)}
        <div className="mx-[0.3cqw] h-[2.4cqw] w-px bg-white/35" />
        {STACKS.map((name) => <Icon key={name} name={name} />)}
      </div>
    </div>
  );
}

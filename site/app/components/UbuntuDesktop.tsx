import { LullIcon } from "./MenuBar";

// Ubuntu's desktop over the mock screen: GNOME's top bar, with Lull's
// icon among the status icons, and the Ubuntu Dock down the left. Sized in
// cqw of the screen, as on a 1920 px display.

export function UbuntuTopBar() {
  return (
    <div className="absolute inset-x-0 top-0 z-10 flex h-[1.7cqw] items-center justify-between bg-black px-[0.6cqw] text-[0.78cqw] font-semibold text-white/95">
      {/* Workspaces: the current one long, the others dots */}
      <div className="flex items-center gap-[0.3cqw] px-[0.3cqw]">
        <span className="h-[0.42cqw] w-[1.6cqw] rounded-full bg-white" />
        <span className="h-[0.42cqw] w-[0.42cqw] rounded-full bg-white/55" />
      </div>
      <span className="absolute left-1/2 -translate-x-1/2">Dec 4&nbsp;&nbsp;09:41</span>
      <div className="flex items-center gap-[0.7cqw] px-[0.3cqw]">
        <span className="flex [&_svg]:h-[0.95cqw] [&_svg]:w-[0.95cqw]" title="Lull"><LullIcon /></span>
        <svg viewBox="0 0 16 16" className="h-[0.9cqw] w-[0.9cqw]" fill="currentColor" aria-hidden>
          <path d="M8 13.5 5.9 11.2a3 3 0 0 1 4.2 0Z" />
          <path d="M8 7.8a5.4 5.4 0 0 1 3.8 1.6l-1 1a4 4 0 0 0-5.6 0l-1-1A5.4 5.4 0 0 1 8 7.8Z" />
          <path d="M8 4.2a9 9 0 0 1 6.4 2.6l-1 1a7.6 7.6 0 0 0-10.8 0l-1-1A9 9 0 0 1 8 4.2Z" />
        </svg>
        <svg viewBox="0 0 16 16" className="h-[0.9cqw] w-[0.9cqw]" fill="currentColor" aria-hidden>
          <path d="M2 6h2.5L8 3v10L4.5 10H2Z" />
          <path d="M10.5 5.2a4 4 0 0 1 0 5.6l-.9-.9a2.7 2.7 0 0 0 0-3.8ZM12.6 3.1a7 7 0 0 1 0 9.8l-.9-.9a5.7 5.7 0 0 0 0-8Z" />
        </svg>
        <svg viewBox="0 0 16 16" className="h-[0.9cqw] w-[0.9cqw]" fill="currentColor" aria-hidden>
          <rect x="5" y="2.5" width="6" height="12" rx="1.3" fill="none" stroke="currentColor" strokeWidth="1.2" />
          <rect x="6.5" y="1.2" width="3" height="1.6" rx="0.5" />
          <rect x="6.4" y="6" width="3.2" height="7.1" rx="0.5" />
        </svg>
      </div>
    </div>
  );
}

// Ubuntu 24.04's Dock, less the browser and mail apps, plus Terminal.
// Icons from the Yaru theme (CC BY-SA 4.0), at 128 px in /public/ubuntu-dock.
const APPS = ["files", "rhythmbox", "writer", "app-center", "help", "terminal"];

export function UbuntuDock() {
  return (
    <div aria-hidden className="absolute bottom-0 left-0 top-[1.7cqw] z-10 flex w-[3.4cqw] flex-col items-center justify-between bg-[#1d1d1d]/85 py-[0.45cqw] backdrop-blur-md">
      <div className="flex flex-col items-center gap-[0.4cqw]">
        {APPS.map((name) => (
          <div key={name} className="relative flex items-center">
            {name === "files" && <span className="absolute -left-[0.42cqw] h-[0.3cqw] w-[0.3cqw] rounded-full bg-[#e95420]" />}
            {/* eslint-disable-next-line @next/next/no-img-element -- tiny fixed-size icons */}
            <img src={`/ubuntu-dock/${name}.png`} alt="" draggable={false} className="block h-[2.5cqw] w-[2.5cqw]" />
          </div>
        ))}
      </div>
      {/* Show Apps */}
      <div className="grid grid-cols-3 gap-[0.22cqw] p-[0.3cqw]">
        {Array.from({ length: 9 }, (_, i) => <span key={i} className="h-[0.32cqw] w-[0.32cqw] rounded-full bg-white/85" />)}
      </div>
    </div>
  );
}

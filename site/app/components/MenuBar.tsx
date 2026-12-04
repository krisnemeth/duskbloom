// A macOS menu bar over the mock screen, with Lull's drop in the status
// area. Sized in cqw, so it scales with the screen.
export default function MenuBar() {
  return (
    <div className="absolute inset-x-0 top-0 z-10 flex h-[3.3%] items-center justify-between bg-black/20 px-[1.4cqw] text-[1.05cqw] font-medium text-white/90 backdrop-blur-md">
      <div className="flex items-center gap-[1.6cqw]">
        <span className="font-semibold">Finder</span>
        {["File", "Edit", "View", "Go", "Window", "Help"].map((m) => (
          <span key={m}>{m}</span>
        ))}
      </div>
      <div className="flex items-center gap-[1.4cqw]">
        <span className="flex items-center rounded-[0.3cqw] bg-white/20 px-[0.5cqw] py-[0.15cqw]" title="Lull">
          <LullIcon />
        </span>
        <WifiIcon />
        <BatteryIcon />
        <span>Thu 4 Dec&nbsp;&nbsp;09:41</span>
      </div>
    </div>
  );
}

// Lull's menu bar glyph: a ring with a soft glow rising through it.
function LullIcon() {
  return (
    <svg viewBox="0 0 18 18" className="h-[1.3cqw] w-[1.3cqw]" aria-hidden>
      <defs>
        <linearGradient id="lull-glow" x1="0" y1="1" x2="0" y2="0">
          <stop offset="0" stopColor="currentColor" />
          <stop offset="0.3" stopColor="currentColor" stopOpacity="0.55" />
          <stop offset="0.62" stopColor="currentColor" stopOpacity="0" />
        </linearGradient>
      </defs>
      <circle cx="9" cy="9" r="6.1" fill="none" stroke="currentColor" strokeWidth="1.3" />
      <circle cx="9" cy="9" r="4.75" fill="url(#lull-glow)" />
    </svg>
  );
}

function WifiIcon() {
  return (
    <svg viewBox="0 0 16 12" className="h-[1.05cqw] w-[1.35cqw]" aria-hidden fill="currentColor">
      <path d="M8 11.5 5.6 9a3.4 3.4 0 0 1 4.8 0Z" />
      <path d="M8 6.2a5.6 5.6 0 0 1 4 1.6l-1.1 1.1a4 4 0 0 0-5.8 0L4 7.8a5.6 5.6 0 0 1 4-1.6Z" />
      <path d="M8 2.6a9.2 9.2 0 0 1 6.5 2.7l-1.1 1.1a7.6 7.6 0 0 0-10.8 0L1.5 5.3A9.2 9.2 0 0 1 8 2.6Z" />
    </svg>
  );
}

function BatteryIcon() {
  return (
    <svg viewBox="0 0 26 12" className="h-[1.05cqw] w-[2.2cqw]" aria-hidden>
      <rect x="0.75" y="0.75" width="22" height="10.5" rx="3" fill="none" stroke="currentColor" strokeOpacity="0.5" strokeWidth="1.2" />
      <rect x="2.5" y="2.5" width="15" height="7" rx="1.6" fill="currentColor" />
      <path d="M24.3 4v4a2 2 0 0 0 0-4Z" fill="currentColor" fillOpacity="0.5" />
    </svg>
  );
}

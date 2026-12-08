// A macOS menu bar over the mock screen, with Lull's icon in the status
// area. Sized in cqw, so it scales with the screen.
export default function MenuBar() {
  return (
    <div className="absolute inset-x-0 top-0 z-10 flex h-[3.3%] items-center justify-between bg-black/20 px-[1.4cqw] text-[1.05cqw] font-medium text-white/90 backdrop-blur-md">
      <div className="flex items-center gap-[1.6cqw]">
        <AppleLogo />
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

// Lull's menu bar glyph, as in the app: the icon's squircle as an outline,
// with a soft glow inside, a little low. Paths from Snapshot.squircle.
export function LullIcon() {
  return (
    <svg viewBox="0 0 18 18" className="h-[1.3cqw] w-[1.3cqw]" aria-hidden>
      <defs>
        <radialGradient id="lull-glow" cx="9" cy="9.7" r="6.36" gradientUnits="userSpaceOnUse">
          <stop offset="0" stopColor="currentColor" />
          <stop offset="0.45" stopColor="currentColor" stopOpacity="0.55" />
          <stop offset="1" stopColor="currentColor" stopOpacity="0" />
        </radialGradient>
      </defs>
      <path fill="currentColor" fillRule="evenodd" d="M16.40 11.96 L16.39 13.27 L16.37 13.81 L16.32 14.22 L16.26 14.56 L16.19 14.85 L16.09 15.10 L15.98 15.32 L15.85 15.52 L15.69 15.69 L15.52 15.85 L15.32 15.98 L15.10 16.09 L14.85 16.19 L14.56 16.26 L14.22 16.32 L13.81 16.37 L13.27 16.39 L11.96 16.40 L6.04 16.40 L4.73 16.39 L4.19 16.37 L3.78 16.32 L3.44 16.26 L3.15 16.19 L2.90 16.09 L2.68 15.98 L2.48 15.85 L2.31 15.69 L2.15 15.52 L2.02 15.32 L1.91 15.10 L1.81 14.85 L1.74 14.56 L1.68 14.22 L1.63 13.81 L1.61 13.27 L1.60 11.96 L1.60 6.04 L1.61 4.73 L1.63 4.19 L1.68 3.78 L1.74 3.44 L1.81 3.15 L1.91 2.90 L2.02 2.68 L2.15 2.48 L2.31 2.31 L2.48 2.15 L2.68 2.02 L2.90 1.91 L3.15 1.81 L3.44 1.74 L3.78 1.68 L4.19 1.63 L4.73 1.61 L6.04 1.60 L11.96 1.60 L13.27 1.61 L13.81 1.63 L14.22 1.68 L14.56 1.74 L14.85 1.81 L15.10 1.91 L15.32 2.02 L15.52 2.15 L15.69 2.31 L15.85 2.48 L15.98 2.68 L16.09 2.90 L16.19 3.15 L16.26 3.44 L16.32 3.78 L16.37 4.19 L16.39 4.73 L16.40 6.04Z M15.10 11.96 L15.09 12.89 L15.08 13.27 L15.05 13.56 L15.00 13.80 L14.95 14.00 L14.88 14.18 L14.80 14.34 L14.71 14.48 L14.60 14.60 L14.48 14.71 L14.34 14.80 L14.18 14.88 L14.00 14.95 L13.80 15.00 L13.56 15.05 L13.27 15.08 L12.89 15.09 L11.96 15.10 L6.04 15.10 L5.11 15.09 L4.73 15.08 L4.44 15.05 L4.20 15.00 L4.00 14.95 L3.82 14.88 L3.66 14.80 L3.52 14.71 L3.40 14.60 L3.29 14.48 L3.20 14.34 L3.12 14.18 L3.05 14.00 L3.00 13.80 L2.95 13.56 L2.92 13.27 L2.91 12.89 L2.90 11.96 L2.90 6.04 L2.91 5.11 L2.92 4.73 L2.95 4.44 L3.00 4.20 L3.05 4.00 L3.12 3.82 L3.20 3.66 L3.29 3.52 L3.40 3.40 L3.52 3.29 L3.66 3.20 L3.82 3.12 L4.00 3.05 L4.20 3.00 L4.44 2.95 L4.73 2.92 L5.11 2.91 L6.04 2.90 L11.96 2.90 L12.89 2.91 L13.27 2.92 L13.56 2.95 L13.80 3.00 L14.00 3.05 L14.18 3.12 L14.34 3.20 L14.48 3.29 L14.60 3.40 L14.71 3.52 L14.80 3.66 L14.88 3.82 L14.95 4.00 L15.00 4.20 L15.05 4.44 L15.08 4.73 L15.09 5.11 L15.10 6.04Z" />
      <path fill="url(#lull-glow)" d="M14.40 11.16 L14.39 12.12 L14.38 12.51 L14.34 12.81 L14.30 13.05 L14.24 13.27 L14.18 13.45 L14.09 13.61 L14.00 13.76 L13.88 13.88 L13.76 14.00 L13.61 14.09 L13.45 14.18 L13.27 14.24 L13.05 14.30 L12.81 14.34 L12.51 14.38 L12.12 14.39 L11.16 14.40 L6.84 14.40 L5.88 14.39 L5.49 14.38 L5.19 14.34 L4.95 14.30 L4.73 14.24 L4.55 14.18 L4.39 14.09 L4.24 14.00 L4.12 13.88 L4.00 13.76 L3.91 13.61 L3.82 13.45 L3.76 13.27 L3.70 13.05 L3.66 12.81 L3.62 12.51 L3.61 12.12 L3.60 11.16 L3.60 6.84 L3.61 5.88 L3.62 5.49 L3.66 5.19 L3.70 4.95 L3.76 4.73 L3.82 4.55 L3.91 4.39 L4.00 4.24 L4.12 4.12 L4.24 4.00 L4.39 3.91 L4.55 3.82 L4.73 3.76 L4.95 3.70 L5.19 3.66 L5.49 3.62 L5.88 3.61 L6.84 3.60 L11.16 3.60 L12.12 3.61 L12.51 3.62 L12.81 3.66 L13.05 3.70 L13.27 3.76 L13.45 3.82 L13.61 3.91 L13.76 4.00 L13.88 4.12 L14.00 4.24 L14.09 4.39 L14.18 4.55 L14.24 4.73 L14.30 4.95 L14.34 5.19 L14.38 5.49 L14.39 5.88 L14.40 6.84Z" />
    </svg>
  );
}

// The Apple menu's logo, outlined from the system font's U+F8FF glyph
// (only Apple's own fonts have it, so it's drawn rather than typed).
function AppleLogo() {
  return (
    <svg viewBox="0 0 697.8 833.5" className="h-[1.2cqw] w-auto -translate-y-[0.08cqw]" aria-label="Apple menu" fill="currentColor">
      <path d="M356.4 222.7Q378.4 222.7 428.2 205.6Q478.0 188.5 514.6 188.5Q574.7 188.5 621.6 220.7Q647.9 239.3 673.8 271.0Q634.8 304.2 616.7 330.1Q584.0 377.0 584.0 433.6Q584.0 495.6 618.7 545.4Q653.3 595.2 697.8 608.4Q679.2 668.5 636.2 733.9Q571.3 832.0 507.3 832.0Q481.9 832.0 437.3 815.9Q392.6 799.8 361.8 799.8Q331.1 799.8 290.3 816.7Q249.5 833.5 224.1 833.5Q147.5 833.5 73.7 703.6Q0.0 575.2 0.0 451.7Q0.0 336.9 56.4 264.6Q112.8 192.4 198.7 192.4Q235.4 192.4 287.4 207.5Q339.4 222.7 356.4 222.7ZM509.3 21.0Q509.3 52.2 494.6 89.4Q480.0 126.5 448.2 158.2Q420.9 185.1 394.0 194.3Q377.0 199.7 342.3 202.6Q343.3 128.4 381.1 74.2Q418.9 20.0 506.3 0.0Q508.3 6.3 508.8 11.2Q509.3 16.1 509.3 21.0Z" />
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

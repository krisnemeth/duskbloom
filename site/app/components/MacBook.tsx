// A 16" MacBook Pro, front on, drawn in CSS: space black lid with a thin
// bezel and notch, and the base beneath. `children` fill the screen, which
// is a size container, so what's inside can scale with `cqw` units.
export default function MacBook({ children }: { children: React.ReactNode }) {
  return (
    <div className="relative mx-auto w-full select-none">
      {/* Lid */}
      <div
        className="relative mx-auto w-[88%] rounded-[3.2%/5%] bg-[#0c0c0e] p-[1.35%] pb-[1.9%]"
        style={{
          boxShadow:
            "0 0 0 1px #3c3c42, 0 0 0 2px #121214, inset 0 0 0 1px rgb(255 255 255 / 0.06)",
        }}
      >
        <div
          className="relative overflow-hidden rounded-[1.1%/1.7%] bg-black"
          style={{ aspectRatio: "3456 / 2234", containerType: "inline-size" }}
        >
          {children}
          {/* Notch with its camera */}
          <div className="absolute left-1/2 top-0 z-20 h-[3.4%] w-[11.5%] -translate-x-1/2 rounded-b-[0.9cqw] bg-[#0c0c0e]">
            <div className="absolute left-1/2 top-1/2 h-[0.45cqw] w-[0.45cqw] -translate-x-1/2 -translate-y-1/2 rounded-full bg-[#1b1d26] ring-1 ring-[#25283a]" />
          </div>
          {/* A faint reflection across the glass */}
          <div className="pointer-events-none absolute inset-0 z-10 bg-[linear-gradient(115deg,rgb(255_255_255/0.06)_0%,rgb(255_255_255/0)_38%)]" />
        </div>
      </div>
      {/* Hinge and base */}
      <div className="relative mx-auto h-[0.5vw] max-h-[6px] w-[86%] rounded-b-sm bg-gradient-to-b from-[#1d1d20] to-[#2a2a2e]" />
      <div className="relative mx-auto aspect-[100/2.6] w-full rounded-b-[45%_100%] rounded-t-[0.3%] bg-gradient-to-b from-[#45454b] via-[#2b2b30] to-[#18181b] shadow-[0_30px_60px_-20px_rgb(0_0_0/0.8)]">
        {/* The scoop for opening the lid */}
        <div className="absolute left-1/2 top-0 h-[38%] w-[14%] -translate-x-1/2 rounded-b-[40%] bg-gradient-to-b from-[#16161a] to-[#2a2a2f]" />
        <div className="absolute inset-x-[1%] top-0 h-px bg-white/25" />
      </div>
    </div>
  );
}

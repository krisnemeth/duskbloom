import Image from "next/image";
import frame from "../../public/thinkpad.png";

// A ThinkPad-style laptop, front on, for Linux visitors: the frame
// (public/thinkpad.png, 2204 × 1166, from a front-view template) with
// `children` drawn over its screen. Like the MacBook, the screen is a size
// container, so what's inside can scale with `cqw` units.
//
// The screen's rectangle in the frame, in percent: 1600 × 900 at 302, 111.
const SCREEN = { left: 13.7024, top: 9.5197, width: 72.5953, height: 77.1870 };

export default function ThinkPad({ children }: { children: React.ReactNode }) {
  return (
    <div className="relative mx-auto w-full select-none" style={{ aspectRatio: `${frame.width} / ${frame.height}` }}>
      {/* Its shadow on the page */}
      <div aria-hidden className="absolute -bottom-[3%] left-[4%] right-[4%] h-[7%] rounded-[50%] bg-black/20 blur-2xl dark:bg-black/70" />
      <Image
        src={frame}
        alt=""
        priority
        sizes="(min-width: 1120px) 1088px, 100vw"
        className="pointer-events-none absolute inset-0 h-full w-full"
      />
      <div
        className="absolute isolate overflow-hidden bg-black"
        style={{
          left: `${SCREEN.left}%`,
          top: `${SCREEN.top}%`,
          width: `${SCREEN.width}%`,
          height: `${SCREEN.height}%`,
          containerType: "inline-size",
        }}
      >
        {children}
      </div>
    </div>
  );
}

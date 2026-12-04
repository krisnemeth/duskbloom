import Image from "next/image";
import frame from "../../public/macbook-pro-16.png";

// A 16" MacBook Pro, front on: a photographic frame (public/macbook-pro-16.png,
// 3793 × 2317) with its screen cut out, and `children` filling the screen
// underneath. The screen is a size container, so what's inside can scale
// with `cqw` units.
//
// The screen's rectangle in the frame, in percent, measured from the cutout.
// It's the panel's own 3456 × 2234 shape, so the videos fit exactly.
const SCREEN = { left: 9.043, top: 2.2011, width: 81.9141, height: 86.6638 };

export default function MacBook({ children }: { children: React.ReactNode }) {
  return (
    <div className="relative mx-auto w-full select-none" style={{ aspectRatio: `${frame.width} / ${frame.height}` }}>
      {/* Its shadow on the page: a soft spread, and a tight contact shadow */}
      <div aria-hidden className="absolute -bottom-[3%] left-[5%] right-[5%] h-[7%] rounded-[50%] bg-black/20 blur-2xl dark:bg-black/70" />
      <div aria-hidden className="absolute -bottom-[0.4%] left-[3%] right-[3%] h-[1.6%] rounded-[50%] bg-black/30 blur-md dark:bg-black/80" />

      {/* Screen, a hair larger than the cutout so no page shows at its edge */}
      <div
        className="absolute isolate overflow-hidden bg-black"
        style={{
          left: `calc(${SCREEN.left}% - 1px)`,
          top: `calc(${SCREEN.top}% - 1px)`,
          width: `calc(${SCREEN.width}% + 2px)`,
          height: `calc(${SCREEN.height}% + 2px)`,
          containerType: "inline-size",
        }}
      >
        {children}
      </div>

      <Image
        src={frame}
        alt=""
        priority
        sizes="(min-width: 1120px) 1088px, 100vw"
        className="pointer-events-none absolute inset-0 h-full w-full"
      />
    </div>
  );
}

// The panels the Overview and Features grids are built from.

export function Card({ title, body, children, className = "" }: {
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

export const gradient = (c: [string, string, string], angle = 135) =>
  `linear-gradient(${angle}deg, ${c[0]}, ${c[1]} 50%, ${c[2]})`;

export function Tile({ colors, className = "", angle, children }: {
  colors: [string, string, string]; className?: string; angle?: number; children?: React.ReactNode;
}) {
  return (
    <div className={`relative overflow-hidden ${className}`} style={{ background: gradient(colors, angle) }}>
      <div className="grain" />
      {children}
    </div>
  );
}

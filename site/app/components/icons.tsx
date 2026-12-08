// Small line icons (Lucide's shapes), plus GitHub's mark.
type Props = { className?: string };

function Line({ className = "size-4", children }: Props & { children: React.ReactNode }) {
  return (
    <svg viewBox="0 0 24 24" className={className} fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden>
      {children}
    </svg>
  );
}

export const SunIcon = (p: Props) => (
  <Line {...p}><circle cx="12" cy="12" r="4" /><path d="M12 2v2M12 20v2M4.93 4.93l1.41 1.41M17.66 17.66l1.41 1.41M2 12h2M20 12h2M6.34 17.66l-1.41 1.41M19.07 4.93l-1.41 1.41" /></Line>
);
export const MoonIcon = (p: Props) => <Line {...p}><path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z" /></Line>;
export const MonitorIcon = (p: Props) => <Line {...p}><rect x="2" y="3" width="20" height="14" rx="2" /><path d="M8 21h8M12 17v4" /></Line>;
export const MenuIcon = (p: Props) => <Line {...p}><path d="M4 6h16M4 12h16M4 18h16" /></Line>;
export const CloseIcon = (p: Props) => <Line {...p}><path d="M18 6 6 18M6 6l12 12" /></Line>;
export const CheckIcon = (p: Props) => <Line {...p}><path d="M20 6 9 17l-5-5" /></Line>;

export const DownloadIcon = (p: Props) => <Line {...p}><path d="M12 3v12M7 10l5 5 5-5M5 21h14" /></Line>;
export const ArrowLeftIcon = (p: Props) => <Line {...p}><path d="M19 12H5M12 19l-7-7 7-7" /></Line>;

export function GitHubIcon({ className = "" }: Props) {
  return (
    <svg viewBox="0 0 16 16" className={className} aria-hidden fill="currentColor">
      <path d="M8 0a8 8 0 0 0-2.53 15.59c.4.07.55-.17.55-.38v-1.33c-2.23.48-2.7-1.07-2.7-1.07-.36-.92-.89-1.17-.89-1.17-.73-.5.06-.49.06-.49.8.06 1.23.83 1.23.83.71 1.22 1.87.87 2.33.66.07-.52.28-.87.5-1.07-1.78-.2-3.65-.89-3.65-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82a7.6 7.6 0 0 1 4 0c1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48v2.2c0 .21.15.46.55.38A8 8 0 0 0 8 0Z" />
    </svg>
  );
}
export const PencilIcon = (p: Props) => (
  <Line {...p}><path d="M21.17 6.81a1 1 0 0 0-3.98-3.98L3.84 16.17a2 2 0 0 0-.5.83l-1.32 4.35a.5.5 0 0 0 .62.62l4.35-1.32a2 2 0 0 0 .83-.5zM15 5l4 4" /></Line>
);
export const PointerIcon = (p: Props) => (
  <Line {...p}><path d="M14 4.1 12 6M5.1 8l-2.9-.8M6 12l-1.9 2M7.2 2.2 8 5.1M9.04 9.69a.5.5 0 0 1 .65-.65l11 4.5a.5.5 0 0 1-.07.95l-4.35 1.04a1 1 0 0 0-.74.74l-1.04 4.35a.5.5 0 0 1-.95.07z" /></Line>
);

"use client";

import { isPlainClick, scrollToSection } from "../lib/scroll";

// A link to a section of this page that scrolls there the way the navbar does.
export default function SectionLink({ id, className, children }: { id: string; className?: string; children: React.ReactNode }) {
  return (
    <a
      href={`#${id}`}
      className={className}
      onClick={(e) => {
        if (!isPlainClick(e) || !document.getElementById(id)) return;
        e.preventDefault();
        history.pushState(null, "", `#${id}`);
        scrollToSection(id);
      }}
    >
      {children}
    </a>
  );
}

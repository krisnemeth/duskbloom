"use client";

import { usePlatform } from "../lib/platform";

// The Ubuntu Dock in the showcase uses Yaru's icons, whose licence asks for
// a credit; Linux visitors are the ones who see them.
export default function IconCredit() {
  if (usePlatform() !== "linux") return null;
  return (
    <>
      <span aria-hidden>·</span>
      <span>
        Ubuntu icons:{" "}
        <a href="https://github.com/ubuntu/yaru" target="_blank" rel="noopener noreferrer" className="text-muted hover:text-text">Yaru</a>,{" "}
        <a href="https://creativecommons.org/licenses/by-sa/4.0/" target="_blank" rel="noopener noreferrer" className="text-muted hover:text-text">CC BY-SA 4.0</a>
      </span>
    </>
  );
}

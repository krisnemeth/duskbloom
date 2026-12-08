"use client";

import { useSyncExternalStore } from "react";

export type Platform = "mac" | "linux";

// Linux desktops say "Linux" (or "X11") in their user agent; Android does
// too, but it's a phone, so it gets the Mac like everyone else.
function detect(): Platform {
  const ua = navigator.userAgent;
  return /Linux|X11/.test(ua) && !/Android/.test(ua) ? "linux" : "mac";
}

// For checking either version: ?platform=linux or ?platform=mac.
function fromURL(): Platform | null {
  const value = new URLSearchParams(location.search).get("platform");
  return value === "linux" || value === "mac" ? value : null;
}

function snapshot(): Platform {
  return fromURL() ?? detect();
}

// Neither changes while the page is open.
const subscribe = () => () => {};

/** The visitor's desktop, for showing the right install and mockup. The
 * server renders the Mac; a Linux visitor switches on hydration. */
export function usePlatform(): Platform {
  return useSyncExternalStore(subscribe, snapshot, () => "mac");
}

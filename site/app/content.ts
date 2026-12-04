// Everything the landing page says, in one place, so updates to the app
// are a one-file change here.

export const VERSION = "0.2";
export const REPO = "https://github.com/krisnemeth/drift";
export const INSTALL = "curl -fsSL https://raw.githubusercontent.com/krisnemeth/drift/main/install.sh | bash";
export const AUTHOR = { name: "Krisztian Nemeth", site: "krisnemeth.dev", url: "https://krisnemeth.dev" };

export type Preset = {
  id: string;
  name: string;
  /** Light end, mid-tone, dark end: the shader's three colours. */
  colors: [string, string, string];
};

// Matches Presets.swift. Each has a looping video in /public/videos,
// rendered by the app itself: `Drift --video <out.mp4> <id> 12`.
export const PRESETS: Preset[] = [
  { id: "wisteria-disco", name: "Wisteria Disco", colors: ["#e0a07f", "#7d52c4", "#140b2e"] },
  { id: "black-ice", name: "Black Ice", colors: ["#7e9dad", "#386164", "#0a1a1d"] },
  { id: "maple-mayhem", name: "Maple Mayhem", colors: ["#e0a252", "#b5441f", "#0b231a"] },
  { id: "lagoon", name: "Lagoon", colors: ["#d6b88c", "#25a3cf", "#0d3324"] },
  { id: "hanami-afterparty", name: "Hanami Afterparty", colors: ["#d8a3b5", "#c94f7c", "#22091c"] },
  { id: "tidewater", name: "Tidewater", colors: ["#a47451", "#3b899a", "#000116"] },
  { id: "grainient", name: "Grainient", colors: ["#FF9FFC", "#5227FF", "#B497CF"] },
];

export const REQUIREMENTS = ["Apple silicon (M1 or later)", "macOS 14 Sonoma or later", "1.4 MB"];

/** Measured on an M1 MacBook driving its own display and a 1440p monitor. */
export const COST = [
  { label: "30 fps, default", cpu: "5.9%", gpu: "+11%" },
  { label: "15 fps", cpu: "3.1%", gpu: "+4%" },
  { label: "Covered or locked", cpu: "0%", gpu: "0%" },
];

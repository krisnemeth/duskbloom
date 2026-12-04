// Everything the landing page says, in one place, so updates to the app
// are a one-file change here.

export const VERSION = "0.3";
export const REPO = "https://github.com/krisnemeth/lull";
export const INSTALL = "curl -fsSL https://raw.githubusercontent.com/krisnemeth/lull/main/install.sh | bash";
export const AUTHOR = { name: "Krisztian Nemeth", site: "krisnemeth.dev", url: "https://krisnemeth.dev" };

export type Preset = {
  id: string;
  name: string;
  /** Light end, mid-tone, dark end: the shader's three colours. */
  colors: [string, string, string];
};

// Matches Presets.swift. Each has a looping video in /public/videos,
// rendered by the app itself: `Lull --video <out.mp4> <id> 12`.
export const PRESETS: Preset[] = [
  { id: "wisteria-disco", name: "Wisteria Disco", colors: ["#e0a07f", "#7d52c4", "#140b2e"] },
  { id: "black-ice", name: "Black Ice", colors: ["#7e9dad", "#386164", "#0a1a1d"] },
  { id: "maple-mayhem", name: "Maple Mayhem", colors: ["#e0a252", "#b5441f", "#0b231a"] },
  { id: "lagoon", name: "Lagoon", colors: ["#d6b88c", "#25a3cf", "#0d3324"] },
  { id: "hanami-afterparty", name: "Hanami Afterparty", colors: ["#d8a3b5", "#c94f7c", "#22091c"] },
  { id: "tidewater", name: "Tidewater", colors: ["#a47451", "#3b899a", "#000116"] },
  { id: "grainient", name: "Grainient", colors: ["#FF9FFC", "#5227FF", "#B497CF"] },
];

export type StyleDemo = { id: string; name: string; blurb: string; preset: string };

// Matches Styles.swift. Each is shown in a different palette, since any
// palette goes with any style. Videos in /public/videos/styles, rendered by
// the app: `Lull --video <out.mp4> <preset> 10 <style> 960 620`.
export const STYLES: StyleDemo[] = [
  { id: "grainient", name: "Grainient", blurb: "A warped gradient with film grain.", preset: "wisteria-disco" },
  { id: "clean", name: "Clean", blurb: "The same, smooth as glass.", preset: "lagoon" },
  { id: "aurora", name: "Aurora", blurb: "Curtains of light from the top of the screen.", preset: "tidewater" },
  { id: "soft-aurora", name: "Soft Aurora", blurb: "Two soft bands, slowly breathing.", preset: "hanami-afterparty" },
  { id: "orb", name: "Orb", blurb: "A glowing ring with light running round it.", preset: "black-ice" },
  { id: "blinds", name: "Blinds", blurb: "Gradient slats that sway under a drifting light.", preset: "maple-mayhem" },
];

export const REQUIREMENTS = ["Apple silicon (M1 or later)", "macOS 14 Sonoma or later", "1.4 MB"];

/** Measured on an M1 MacBook driving its own display and a 1440p monitor. */
export const COST = [
  { label: "30 fps, default", cpu: "5.9%", gpu: "+11%" },
  { label: "15 fps", cpu: "3.1%", gpu: "+4%" },
  { label: "Covered or locked", cpu: "0%", gpu: "0%" },
];

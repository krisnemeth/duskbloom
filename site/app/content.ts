// Everything the landing page says, in one place, so updates to the app
// are a one-file change here.

export const VERSION = "0.3";
export const REPO = "https://github.com/krisnemeth/lull";
/** The latest release's installer: open it and drag Lull into Applications. */
export const DOWNLOAD = `${REPO}/releases/latest/download/Lull.dmg`;
export const INSTALL = "curl -fsSL https://raw.githubusercontent.com/krisnemeth/lull/main/install.sh | bash";
/** Lull for GNOME: a GNOME Shell extension, installed from its repo. */
export const LINUX_REPO = "https://github.com/krisnemeth/lull-gnome";
export const LINUX_UUID = "lull@krisnemeth.github.io";
export const LINUX_INSTALL = [`git clone ${LINUX_REPO}.git`, "cd lull-gnome", "./install.sh"];
/** The Linux install as one line, to paste. */
export const LINUX_INSTALL_LINE = LINUX_INSTALL.join(" && ");
export const LINUX_REQUIREMENTS = ["GNOME 45 or later", "Ubuntu 24.04, Debian 13, Fedora 39 or later"];
export const AUTHOR = {
  name: "Krisztian Nemeth",
  github: "https://github.com/krisnemeth",
  /** A square photo in public/, e.g. "/me.jpg"; until then, initials. */
  photo: "/me.jpg" as string | null,
  /** The portfolio needs a new domain; until then it isn't linked. */
  portfolio: null as string | null,
};

export type Preset = {
  id: string;
  name: string;
  /** Light end, mid-tone, dark end: the shader's three colours. */
  colors: [string, string, string];
};

// Matches Presets.swift.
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
// palette goes with any style. The showcase videos in /public/videos/showcase
// are rendered by the app: `Lull --video <out.mp4> <preset> 10 <style>`.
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
  { label: "60 fps", cpu: "9.0%", gpu: "+23%" },
  { label: "Covered", cpu: "0%", gpu: "0%" },
];

/** GPU time per frame on an M1, in ms, at each style's own render
 * resolution (`Lull --bench`; see the README). */
export const STYLE_COST = [
  { style: "Grainient", retina: 1.9, ultrawide: 2.1 },
  { style: "Aurora", retina: 0.9, ultrawide: 3.1 },
  { style: "Soft Aurora", retina: 1.2, ultrawide: 2.5 },
  { style: "Orb", retina: 2.9, ultrawide: 3.7 },
  { style: "Blinds", retina: 1.5, ultrawide: 1.8 },
];

// The changelog, newest first. Each release is a short post: what changed,
// shown, then the details.
export type ChangelogMedia =
  | { kind: "video"; src: string; poster: string; alt: string }
  | { kind: "gallery"; items: { src: string; label: string }[] }
  | { kind: "image"; src: string; alt: string; width: number; height: number }
  | { kind: "palette"; name: string; colors: { label: string; hex: string }[] }
  | { kind: "icon" };

export type Release = {
  version: string;
  /** ISO date it shipped. */
  date: string;
  title: string;
  intro: string;
  media: ChangelogMedia[];
  items?: string[];
  outro?: string;
};

export const CHANGELOG: Release[] = [
  {
    version: "1.1.0",
    date: "2026-12-08",
    title: "Linux, and updates from the menu",
    intro: "Lull now runs on Linux too, and keeps itself up to date. When there's a new version, it's waiting at the top of Lull's menu.",
    media: [],
    items: [
      "Lull for GNOME: the same six styles and palettes, plus your own, as an extension for GNOME 45 or later (Ubuntu 24.04, Debian 13, Fedora 39 and later)",
      "Updates on the Mac: choose the new version at the top of the menu to download it, then Restart to Update. Lull swaps itself in the background and opens again",
      "Updates on Linux: the same, except the last step is Log Out to Update, since GNOME runs new extension code from your next sign-in",
    ],
    outro: "Updating from the menu starts with this version, so install it once the usual way: run the install command again on the Mac, or git pull and ./install.sh on Linux.",
  },
  {
    version: "1.0.2",
    date: "2026-12-04",
    title: "Speeds you can see",
    intro: "Speed always worked, but its steps were too close together to notice: every style drifts slowly, and twice a slow drift still looks slow. They're now much further apart.",
    media: [],
    items: [
      "Slow: 0.4× (was 0.5×)",
      "Normal: 1×, as before",
      "Fast: 3× (was 2×)",
    ],
    outro: "If you'd picked Slow or Fast, Lull moves you to the new Slow or Fast.",
  },
  {
    version: "1.0.1",
    date: "2026-12-04",
    title: "Your own colours",
    intro: "Make palettes of your own. Choose Add Custom… under any style's palettes, pick three colours, give them a name, and watch the desktop change as you go. Nothing is kept until you save.",
    media: [
      {
        kind: "palette",
        name: "My palette",
        colors: [
          { label: "Light", hex: "#F4C9A8" },
          { label: "Mid-tone", hex: "#C0607A" },
          { label: "Dark", hex: "#2B1B3A" },
        ],
      },
      { kind: "image", src: "/changelog/dmg.jpg", alt: "Lull's installer window: the Lull icon, an arrow, and the Applications folder", width: 1320, height: 840 },
    ],
    items: [
      "Custom palettes: as many as you like, each with its own name, listed under Custom in every style",
      "Edit or delete one: hold Option in the menu and choose Edit",
      "Hex or colour picker: type a hex code or pick with the colour well, and the desktop follows as you go",
      "Start from a preset: copy any built-in palette and tweak it",
      "A proper installer: Lull now comes as a disk image, so open it and drag Lull into Applications",
    ],
    outro: "The Seasonal palette is gone. If you were using it, Lull stays on the palette it was showing this month, and new installs start on Wisteria Disco.",
  },
  {
    version: "0.3.0",
    date: "2026-12-04",
    title: "Six styles",
    intro: "Lull now has six styles, and every palette works with every one. Pick a style under Wallpaper in the menu bar, then a palette from its submenu.",
    media: [
      { kind: "video", src: "/videos/showcase/aurora.mp4", poster: "/videos/showcase/aurora.jpg", alt: "The Aurora style: curtains of light falling from the top of the screen" },
      {
        kind: "gallery",
        items: [
          { src: "/videos/showcase/grainient.jpg", label: "Grainient" },
          { src: "/videos/showcase/clean.jpg", label: "Clean" },
          { src: "/videos/showcase/aurora.jpg", label: "Aurora" },
          { src: "/videos/showcase/soft-aurora.jpg", label: "Soft Aurora" },
          { src: "/videos/showcase/orb.jpg", label: "Orb" },
          { src: "/videos/showcase/blinds.jpg", label: "Blinds" },
        ],
      },
    ],
    items: [
      "Grainient: the warped gradient with film grain",
      "Clean: the same, without grain (replaces the Film Grain switch)",
      "Aurora: curtains of light from the top of the screen",
      "Soft Aurora: two soft bands, one per palette colour",
      "Orb: a glowing ring with light running round it",
      "Blinds: gradient slats that sway under a drifting light",
    ],
    outro: "Also: the menu bar icon now matches the app icon's shape.",
  },
  {
    version: "0.2.1",
    date: "2026-12-04",
    title: "Drift is now Lull",
    intro: "A new name, with a new icon and menu bar glyph. Nothing else changes.",
    media: [{ kind: "icon" }],
    outro: "If you had Drift installed, installing Lull replaces it. Turn off Match System Wallpaper in Drift first if you want your own wallpaper back.",
  },
  {
    version: "0.2.0",
    date: "2026-12-04",
    title: "First public release",
    intro: "An animated gradient wallpaper for every display, in a small app that lives in the menu bar.",
    media: [{ kind: "video", src: "/videos/showcase/grainient.mp4", poster: "/videos/showcase/grainient.jpg", alt: "The Grainient style: a slowly warping gradient with film grain" }],
    items: [
      "Rendered with Metal at each panel's native resolution",
      "Presets from the Grainient palettes",
      "Displays: a different pattern on each, the same on each, or one pattern across all",
      "Text overlay: up to three lines, square or rectangle, nine fonts",
      "Matches the system wallpaper, so Mission Control and the lock screen fit",
      "Pauses itself when covered, locked, asleep or (optionally) on battery",
    ],
  },
];

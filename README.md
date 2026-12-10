# Duskbloom

Animated gradient wallpapers for macOS. Duskbloom (called Lull until 1.3.0) is a lightweight menu-bar app
that draws a slowly shifting gradient behind your desktop icons, on every
display and every Space.

There's also a Linux version, [Duskbloom for GNOME](https://github.com/krisnemeth/duskbloom-gnome):
the same styles and palettes as a GNOME Shell extension. See
[On Linux](#on-linux) below.

- **Native and light.** Written in Swift with a Metal shader. Each display
  renders at its panel's real resolution, paced by its own display link at
  30 fps, and stops completely when the desktop is covered, the screen is
  locked or asleep, or the screensaver is on.
- **Seven styles:** Grainient (a warped gradient with film grain), Clean (the
  same without grain), Aurora, Soft Aurora, Orb, Blinds and B-Wall (a wall
  of glowing threads with light swelling behind it).
- **Palettes**: eight built in, plus your own, named and saved, with any three colours.
  Every palette works with every style. Switching palettes blends smoothly
  into the new colours.
- **Multiple displays:** a different pattern on each, the same on each, or
  one pattern flowing across all of them.
- **Text:** up to three lines in the middle of the screen ("WORK WORK
  WORK"), in a square or rectangle box, in one of eighteen fonts, six of
  them monospace, with adjustable letter and line spacing.
- **Matches the system wallpaper.** Mission Control, the lock screen and the
  login window show macOS's own wallpaper, not Duskbloom's window, so Duskbloom
  sets that wallpaper to a still of each display's current frame and keeps
  it up to date. Turning off *Match System Wallpaper* puts your own back.
- **Save Still as PNG** saves the wallpaper, text included, at the
  display's full native resolution.
- Speed, frame rate, resolution, pause on battery, open at login.
- **Updates itself.** When there's a new release, it's at the top of the
  menu. Choose it to download, then *Restart to Update*.

Requires a Mac with Apple silicon (M1 or later) and macOS 14 Sonoma or later,
or Linux with GNOME 45 or later.

## What it costs

Measured on an M1 MacBook driving its built-in display (2560 × 1600)
and a 2560 × 1440 monitor, both sharp:

| Setting | CPU (one core) | GPU utilisation |
| --- | --- | --- |
| 30 fps (default) | 5.9% | +11% |
| 15 fps | 3.1% | +4% |
| 60 fps | 9.0% | +23% |
| Paused or covered | 0% | 0% |

GPU utilisation is over a 6% baseline with Duskbloom not running. Most of the
cost isn't the shader (about 1.6 ms of GPU time per 1440p frame; run
`Duskbloom --bench`) but macOS recompositing everything above the desktop
whenever the wallpaper changes. Every live wallpaper pays that, so frame
rate matters far more than resolution.

The table is for Grainient. GPU time per frame on an M1, at the
resolution each style renders at:

| Style | MacBook Retina (2560 × 1600) | 3440 × 1440 |
| --- | --- | --- |
| Grainient, Clean | 1.9 ms | 2.1 ms |
| Aurora | 0.9 ms | 3.1 ms |
| Soft Aurora | 1.2 ms | 2.5 ms |
| Orb | 2.9 ms | 3.7 ms |
| Blinds | 1.5 ms | 1.8 ms |
| B-Wall | 1.2 ms | 3.4 ms |

The auroras and B-Wall are soft glow with no fine detail, so they render at a
lower resolution (0.75 and 0.5 pixels per point) and the display scales them up.

## Installation

### On a Mac

Open **Terminal** and paste:

```sh
curl -fsSL https://raw.githubusercontent.com/krisnemeth/duskbloom/main/install.sh | bash
```

That downloads the latest release, puts Duskbloom in your Applications folder
and opens it. Look for the drop icon in your menu bar. Run the same command
again to update.

The script ([`install.sh`](install.sh)) is short; read it first if you like.
Duskbloom isn't notarised by Apple yet, and installing from the terminal avoids
the "can't be opened" warning a downloaded copy would get.

**Or download it:** get [`Duskbloom.dmg`](https://github.com/krisnemeth/duskbloom/releases/latest/download/Duskbloom.dmg),
open it and drag Duskbloom into Applications. The first time, macOS will stop it:
open System Settings, then Privacy & Security, and click Open Anyway.

**From source** (needs Xcode or the Command Line Tools):

```sh
git clone https://github.com/krisnemeth/duskbloom.git && cd duskbloom
make install   # build dist/Duskbloom.app and copy it to /Applications
make dmg       # or build dist/Duskbloom.dmg, the drag-to-Applications installer
make run       # or just build and run, for development
```

### On Linux

Duskbloom for GNOME needs GNOME 45 or later: Ubuntu 24.04, Debian 13, Fedora 39
or later. It works on Wayland and X11. Open a terminal and paste:

```sh
git clone https://github.com/krisnemeth/duskbloom-gnome.git && cd duskbloom-gnome && ./install.sh
```

GNOME only picks up a new extension when you sign in, so log out and back
in, then turn it on:

```sh
gnome-extensions enable duskbloom@krisnemeth.github.io
```

Duskbloom's icon appears in the top bar. To update, run `git pull && ./install.sh`
in the `duskbloom-gnome` folder. To remove it, run
`gnome-extensions uninstall duskbloom@krisnemeth.github.io`.

## Uninstall

On a Mac:

1. In Duskbloom's menu, turn off **Match System Wallpaper** to get your own
   wallpaper back.
2. Quit Duskbloom, then remove it and its files:

```sh
rm -rf /Applications/Duskbloom.app ~/Applications/Duskbloom.app "$HOME/Library/Application Support/Duskbloom"
defaults delete com.krisnemeth.duskbloom
```

## Command line

```sh
Duskbloom --still out.png [width height [style [palette]]]
                                      # save the current wallpaper and text (default 2560 × 1440)
Duskbloom --bench [style]             # GPU time per frame at common display sizes
Duskbloom --render-glyph out.png      # the menu bar glyph at 8×, on light and dark
Duskbloom --video out.mp4 palette [seconds [style]]
                                      # a looping video, for the website
Duskbloom --check-update [as-version] # check for, download and unpack a newer release
DUSKBLOOM_DEBUG=1 Duskbloom           # log each display's real frame rate
```

Run from `.build`, the binary keeps its settings under the `Duskbloom`
defaults domain; the installed app uses `com.krisnemeth.duskbloom`.

## How it works

Each display gets a borderless window at the desktop's window level, which
sits under the desktop icons and every app, ignores the mouse and appears on
all Spaces. The window holds a Metal view running the gradient shader. The
shader is compiled when the app launches, so building needs no Xcode. The
text sits in a layer above the gradient; it's drawn once per change, so it
costs nothing per frame.

The shaders are from React Bits ([Grainient](https://reactbits.dev/backgrounds/grainient),
Aurora, Soft Aurora, Orb and Gradient Blinds), ported from WebGL to Metal.
Each style is a fragment function in one Metal library; they share their
uniforms, so every style takes the same palettes and lays out on the same
canvas (one display, or all of them for *One Pattern Across All*). A wallpaper runs for days rather
than minutes, so the time-driven parts of the shader are wrapped on the CPU
in double precision. Without that, single-precision floats lose the
precision to animate smoothly after a few hours. The other styles run on a
clock that plays back and forth over an hour, for the same reason. `sin()`-based
hashes are replaced with integer (PCG) hashes, which are exact and cheaper.
Each style also has changes of Duskbloom's own, so none is a copy of its
original: Grainient's bands curl under a second, noise-driven warp and fall
to the dark colour at the edges; Aurora's curtain leans and carries fine
rays; Soft Aurora's bands tilt and sway; Orb's ring breathes out of round,
with a second highlight running the other way; and Blinds' slats lean.

| File | What it does |
| --- | --- |
| `Shader.swift` | The Metal shader: Grainient and Clean |
| `ShaderStyles.swift` | The other styles' shaders |
| `Styles.swift` | The styles, and OKLCH for Aurora |
| `Engine.swift` | GPU pipeline, animation clock, palette blending |
| `WallpaperWindow.swift` | The desktop-level window, its Metal layer and display link |
| `Text.swift` | Fonts, the text style, and fitting the text to its box |
| `TextSettings.swift` | The text settings window (SwiftUI) |
| `WallpaperController.swift` | One window per display; pausing on sleep, lock, occlusion and battery |
| `AppDelegate.swift` | The menu bar menu |
| `SystemWallpaper.swift` | Keeps the macOS wallpaper set to a matching still |
| `Snapshot.swift` | Off-screen rendering for PNG stills, the app icon and the benchmark |
| `Updater.swift` | Updates from GitHub releases, from the menu |
| `Migration.swift` | Moves Lull, as Duskbloom was called, to Duskbloom |

## Releasing

```sh
echo 1.3.0 > VERSION
make zip dmg   # → dist/Duskbloom.zip, dist/Lull.zip and dist/Duskbloom.dmg
gh release create v1.3.0 dist/Duskbloom.zip dist/Lull.zip dist/Duskbloom.dmg --title "Duskbloom 1.3.0"
```

`Lull.zip` is the bridge for anyone still on Lull: Lull's updater only
installs a `Lull.app`, so the bridge is Duskbloom labelled as Lull, with
`Duskbloom.app` inside. Opened, it installs Duskbloom beside itself and removes
itself, and Duskbloom takes Lull's settings (`Migration.swift`). Attach it to
every release for a while.

Duskbloom's menu offers the release to everyone within six hours. Then add it
to the website's changelog (`CHANGELOG` in `app/content.ts` in
[duskbloom-site](https://github.com/krisnemeth/duskbloom-site)). A new style also
goes in the site's showcase: see that repo's README.

## Website

The website is its own repo, [krisnemeth/duskbloom-site](https://github.com/krisnemeth/duskbloom-site).
Its showcase videos are rendered by this app (`Duskbloom --video`).

## Credits

Shaders adapted from Grainient, Aurora, Soft Aurora, Orb and Gradient
Blinds by [React Bits](https://reactbits.dev) (MIT + Commons Clause).

Fonts from [Google Fonts](https://fonts.google.com), under the SIL Open Font
License (licences in `Resources/Fonts`): Bebas Neue, Anton, Archivo Black,
Unbounded, Syne, Bungee, Instrument Serif, DM Serif Display, Fraunces,
Caveat Brush, JetBrains Mono, Space Mono, IBM Plex Mono, DM Mono, Major Mono
Display and VT323.

# Drift

Animated gradient wallpapers for macOS. Drift is a lightweight menu-bar app
that draws a slowly shifting, grainy gradient behind your desktop icons,
on every display and every Space.

- **Native and light.** Written in Swift with a Metal shader. Each display
  renders at its panel's real resolution, paced by its own display link at
  30 fps, and stops completely when the desktop is covered, the screen is
  locked or asleep, or the screensaver is on.
- **Presets**, including a *Seasonal* one that changes with the calendar.
  Switching presets blends smoothly into the new colours.
- **Multiple displays:** a different pattern on each, the same on each, or
  one pattern flowing across all of them.
- **Text:** up to three lines in the middle of the screen ("WORK WORK
  WORK"), in a square or rectangle box, in one of nine fonts.
- **Matches the system wallpaper.** Mission Control, the lock screen and the
  login window show macOS's own wallpaper, not Drift's window, so Drift
  sets that wallpaper to a still of each display's current frame and keeps
  it up to date. Turning off *Match System Wallpaper* puts your own back.
- **Save Still as PNG** saves the wallpaper, text included, at the
  display's full native resolution.
- Speed, frame rate, resolution, film grain, pause on battery, open at login.

Requires a Mac with Apple silicon (M1 or later) and macOS 14 Sonoma or later.

## What it costs

Measured on an M1 MacBook driving its built-in display (2560 × 1600)
and a 2560 × 1440 monitor, both sharp:

| Setting | CPU (one core) | GPU utilisation |
| --- | --- | --- |
| 30 fps (default) | 5.9% | +11% |
| 15 fps | 3.1% | +4% |
| 60 fps | 9.0% | +23% |
| Paused or covered | 0% | 0% |

GPU utilisation is over a 6% baseline with Drift not running. Most of the
cost isn't the shader (about 1.6 ms of GPU time per 1440p frame; run
`Drift --bench`) but macOS recompositing everything above the desktop
whenever the wallpaper changes. Every live wallpaper pays that, so frame
rate matters far more than resolution.

## Install

Open **Terminal** and paste:

```sh
curl -fsSL https://raw.githubusercontent.com/krisnemeth/drift/main/install.sh | bash
```

That downloads the latest release, puts Drift in your Applications folder
and opens it. Look for the drop icon in your menu bar. Run the same command
again to update.

The script ([`install.sh`](install.sh)) is short; read it first if you like.
Drift isn't notarised by Apple yet, and installing from the terminal avoids
the "can't be opened" warning a downloaded copy would get.

**From source** (needs Xcode or the Command Line Tools):

```sh
git clone https://github.com/krisnemeth/drift.git && cd drift
make install   # build dist/Drift.app and copy it to /Applications
make run       # or just build and run, for development
```

## Uninstall

1. In Drift's menu, turn off **Match System Wallpaper** to get your own
   wallpaper back.
2. Quit Drift, then remove it and its files:

```sh
rm -rf /Applications/Drift.app ~/Applications/Drift.app "$HOME/Library/Application Support/Drift"
defaults delete com.krisnemeth.drift
```

## Command line

```sh
Drift --still out.png [width height]   # save the current wallpaper and text (default 2560 × 1440)
Drift --bench                          # GPU time per frame at common display sizes
DRIFT_DEBUG=1 Drift                    # log each display's real frame rate
```

Run from `.build`, the binary keeps its settings under the `Drift`
defaults domain; the installed app uses `com.krisnemeth.drift`.

## How it works

Each display gets a borderless window at the desktop's window level, which
sits under the desktop icons and every app, ignores the mouse and appears on
all Spaces. The window holds a Metal view running the gradient shader. The
shader is compiled when the app launches, so building needs no Xcode. The
text sits in a layer above the gradient; it's drawn once per change, so it
costs nothing per frame.

The shader is [Grainient](https://reactbits.dev/backgrounds/grainient) from
React Bits, ported from WebGL to Metal. A wallpaper runs for days rather
than minutes, so the time-driven parts of the shader are wrapped on the CPU
in double precision. Without that, single-precision floats lose the
precision to animate smoothly after a few hours. Its `sin()`-based hashes
are replaced with integer (PCG) hashes, which are exact and cheaper.

| File | What it does |
| --- | --- |
| `Shader.swift` | The Metal shader |
| `Engine.swift` | GPU pipeline, animation clock, palette blending |
| `WallpaperWindow.swift` | The desktop-level window, its Metal layer and display link |
| `Text.swift` | Fonts, the text style, and fitting the text to its box |
| `TextSettings.swift` | The text settings window (SwiftUI) |
| `WallpaperController.swift` | One window per display; pausing on sleep, lock, occlusion and battery |
| `AppDelegate.swift` | The menu bar menu |
| `SystemWallpaper.swift` | Keeps the macOS wallpaper set to a matching still |
| `Snapshot.swift` | Off-screen rendering for PNG stills, the app icon and the benchmark |

## Releasing

```sh
echo 0.2.0 > VERSION
make zip   # → dist/Drift.zip
gh release create v0.2.0 dist/Drift.zip --title "Drift 0.2.0"
```

## Website

The landing page lives in [`site/`](site).

## Credits

Gradient shader adapted from [Grainient](https://reactbits.dev/backgrounds/grainient)
by [React Bits](https://reactbits.dev) (MIT + Commons Clause).

Fonts from [Google Fonts](https://fonts.google.com), under the SIL Open Font
License (licences in `Resources/Fonts`): Bebas Neue, Anton, Archivo Black,
Instrument Serif, DM Serif Display, Space Mono and Caveat Brush.

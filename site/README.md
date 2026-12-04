# Drift website

The landing page, built with Next.js and Tailwind. Copy lives in
`app/content.ts`, so most updates are a change to that one file.

```sh
npm install
npm run dev
```

## Preset videos

The looping videos in `public/videos` are rendered by the app itself, from
the real shader. From the repository root:

```sh
swift build -c release
for p in tidewater black-ice wisteria-disco hanami-afterparty lagoon maple-mayhem grainient; do
  .build/release/Drift --video site/public/videos/$p.mp4 $p 12
done
```

Each is a 12-second seamless loop at 1728 × 1116 (the 16" MacBook Pro's
default resolution), with a poster `.jpg` beside it.

import type { Metadata } from "next";
import Image from "next/image";
import ChangelogVideo from "../components/ChangelogVideo";
import Footer from "../components/Footer";
import Navbar from "../components/Navbar";
import { DownloadIcon } from "../components/icons";
import { CHANGELOG, DOWNLOAD, PRESETS, type ChangelogMedia } from "../content";

export const metadata: Metadata = {
  title: "Changelog · Lull",
  description: "What's new in Lull, release by release.",
};

const formatDate = (iso: string) =>
  new Date(`${iso}T12:00:00Z`).toLocaleDateString("en-GB", { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" });

function Media({ media }: { media: ChangelogMedia }) {
  switch (media.kind) {
    case "video":
      return <ChangelogVideo src={media.src} poster={media.poster} alt={media.alt} />;
    case "gallery":
      return (
        <ul className="grid grid-cols-2 gap-3 sm:grid-cols-3">
          {media.items.map((item) => (
            <li key={item.label}>
              <Image
                src={item.src}
                alt={`The ${item.label} style`}
                width={480}
                height={300}
                sizes="(min-width: 768px) 15rem, 45vw"
                className="aspect-[16/10] w-full rounded-xl border border-line object-cover"
              />
              <div className="mt-2 text-xs text-muted">{item.label}</div>
            </li>
          ))}
        </ul>
      );
    case "image":
      return (
        <Image
          src={media.src}
          alt={media.alt}
          width={media.width}
          height={media.height}
          sizes="(min-width: 768px) 46rem, 100vw"
          className="w-full rounded-2xl border border-line"
        />
      );
    case "palette": {
      const [light, mid, dark] = media.colors.map((c) => c.hex);
      return (
        <div className="overflow-hidden rounded-2xl border border-line bg-panel">
          <div className="h-28 sm:h-36" style={{ background: `linear-gradient(135deg, ${light}, ${mid} 50%, ${dark})` }} />
          <dl className="divide-y divide-line text-sm">
            <div className="flex items-center justify-between px-5 py-3">
              <dt className="text-muted">Name</dt>
              <dd>{media.name}</dd>
            </div>
            {media.colors.map((c) => (
              <div key={c.label} className="flex items-center justify-between px-5 py-3">
                <dt className="text-muted">{c.label}</dt>
                <dd className="flex items-center gap-3 font-mono text-[0.8125rem]">
                  {c.hex}
                  <span className="size-5 rounded-full border border-line" style={{ background: c.hex }} />
                </dd>
              </div>
            ))}
          </dl>
        </div>
      );
    }
    case "icon": {
      const [light, mid, dark] = PRESETS[0].colors;
      return (
        <div
          className="flex aspect-[16/7] w-full items-center justify-center rounded-2xl border border-line"
          style={{ background: `radial-gradient(120% 140% at 30% 20%, ${light} 0%, ${mid} 45%, ${dark} 100%)` }}
        >
          <Image src="/icon.png" alt="Lull's icon" width={144} height={144} className="size-28 drop-shadow-[0_18px_30px_rgb(0_0_0/0.35)] sm:size-36" />
        </div>
      );
    }
  }
}

export default function Changelog() {
  const [latest] = CHANGELOG;
  return (
    <div className="min-h-screen">
      <Navbar />

      <main className="mx-auto max-w-[60rem] px-6 pb-32 pt-34">
        <header className="mb-16 border-b border-line pb-12">
          <div className="text-xs font-medium uppercase tracking-[0.2em] text-faint">Changelog</div>
          <h1 className="mt-4 font-serif text-[3.25rem] leading-[1] tracking-[-0.025em] sm:text-[4rem]">What&apos;s new in Lull.</h1>
          <div className="mt-6 flex flex-wrap items-center gap-x-4 gap-y-3 text-sm text-muted">
            <a href={DOWNLOAD} className="inline-flex items-center gap-2 rounded-full bg-ink px-5 py-2.5 font-semibold text-paper transition-transform active:scale-[0.97]">
              <DownloadIcon /> Download {latest.version}
            </a>
            <span>Every release, newest first.</span>
          </div>
        </header>

        <ol className="flex flex-col gap-20">
          {CHANGELOG.map((release) => (
            <li key={release.version} id={`v${release.version}`} className="grid scroll-mt-28 gap-6 md:grid-cols-[10rem_minmax(0,1fr)] md:gap-10">
              {/* Version and date stay beside the post as it scrolls by */}
              <div className="md:sticky md:top-28 md:self-start">
                <a href={`#v${release.version}`} className="inline-flex rounded-full border border-line px-3 py-1 font-mono text-xs text-text hover:border-faint">
                  {release.version}
                </a>
                <time dateTime={release.date} className="mt-2 block text-sm text-faint">{formatDate(release.date)}</time>
              </div>

              <article>
                <h2 className="font-serif text-[2.25rem] leading-[1.05] tracking-[-0.02em]">{release.title}</h2>
                <p className="mt-3 max-w-[38rem] leading-relaxed text-muted">{release.intro}</p>
                {release.media.length > 0 && (
                  <div className="mt-6 flex flex-col gap-4">
                    {release.media.map((media, i) => <Media key={i} media={media} />)}
                  </div>
                )}
                {release.items && (
                  <ul className="mt-6 flex max-w-[38rem] flex-col gap-2 text-[0.9375rem] leading-relaxed text-muted">
                    {release.items.map((item) => {
                      const cut = item.indexOf(": ");
                      const [name, rest] = cut > 0 ? [item.slice(0, cut), item.slice(cut + 2)] : [null, item];
                      return (
                        <li key={item} className="flex gap-3">
                          <span aria-hidden className="mt-[0.6em] size-1.5 shrink-0 rounded-full bg-faint" />
                          <span>{name && <strong className="font-semibold text-text">{name}: </strong>}{rest}</span>
                        </li>
                      );
                    })}
                  </ul>
                )}
                {release.outro && <p className="mt-5 max-w-[38rem] text-[0.9375rem] leading-relaxed text-muted">{release.outro}</p>}
              </article>
            </li>
          ))}
        </ol>
      </main>

      <Footer />
    </div>
  );
}

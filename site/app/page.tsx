import Image from "next/image";
import Features from "./components/Features";
import Styles from "./components/Styles";
import HeroPreview from "./components/HeroPreview";
import Terminal from "./components/Terminal";
import { AUTHOR, REPO, REQUIREMENTS, VERSION } from "./content";

function GitHubIcon({ className = "" }: { className?: string }) {
  return (
    <svg viewBox="0 0 16 16" className={className} aria-hidden fill="currentColor">
      <path d="M8 0a8 8 0 0 0-2.53 15.59c.4.07.55-.17.55-.38v-1.33c-2.23.48-2.7-1.07-2.7-1.07-.36-.92-.89-1.17-.89-1.17-.73-.5.06-.49.06-.49.8.06 1.23.83 1.23.83.71 1.22 1.87.87 2.33.66.07-.52.28-.87.5-1.07-1.78-.2-3.65-.89-3.65-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82a7.6 7.6 0 0 1 4 0c1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48v2.2c0 .21.15.46.55.38A8 8 0 0 0 8 0Z" />
    </svg>
  );
}

function SectionLabel({ children }: { children: React.ReactNode }) {
  return <div className="text-xs font-medium uppercase tracking-[0.2em] text-faint">{children}</div>;
}

export default function Home() {
  return (
    <div className="min-h-screen">
      {/* Nav */}
      <nav className="sticky top-0 z-50 border-b border-line bg-paper/80 backdrop-blur-xl">
        <div className="mx-auto flex h-14 max-w-[76rem] items-center gap-6 px-6">
          <a href="#top" className="flex items-center gap-2.5 font-semibold tracking-[-0.01em]">
            <Image src="/icon.png" alt="" width={28} height={28} className="-my-1" />
            <span className="font-serif text-[1.5rem] font-normal italic leading-none tracking-[-0.01em]">lull</span>
            <span className="rounded-full border border-line px-2 py-0.5 text-[0.6875rem] font-medium text-faint">v{VERSION}</span>
          </a>
          <div className="ml-auto flex items-center gap-6 text-sm text-muted">
            <a href="#styles" className="hidden hover:text-text sm:block">Styles</a>
            <a href="#features" className="hidden hover:text-text sm:block">Features</a>
            <a href="#install" className="hidden hover:text-text sm:block">Install</a>
            <a href={REPO} className="flex items-center gap-1.5 hover:text-text">
              <GitHubIcon className="h-4 w-4" />
              <span className="hidden sm:inline">GitHub</span>
            </a>
          </div>
        </div>
      </nav>

      {/* Hero */}
      <header id="top" className="mx-auto max-w-[52rem] px-6 pb-14 pt-20 text-center sm:pt-28">
        <div className="inline-flex items-center gap-2 rounded-full border border-line bg-panel px-3 py-1 text-xs text-muted">
          <span className="h-1.5 w-1.5 rounded-full bg-emerald-500" />
          Version {VERSION} · Free · For Apple silicon Macs
        </div>
        <h1 className="mt-7 font-serif text-[3.25rem] leading-[0.98] tracking-[-0.025em] sm:text-[5.25rem]">
          A wallpaper that <em className="italic">drifts</em>.
        </h1>
        <p className="mx-auto mt-6 max-w-[36rem] text-[1.0625rem] leading-relaxed text-muted">
          Lull is a tiny native Mac app that turns your desktop into slowly
          shifting light: gradients, auroras, an orb. It lives in your menu
          bar, runs on Metal, and stops the moment you can&apos;t see it.
        </p>
        <div className="mt-9 flex flex-wrap justify-center gap-3">
          <a href="#install" className="rounded-full bg-ink px-5 py-2.5 text-sm font-semibold text-paper transition-transform active:scale-[0.97]">
            Install Lull
          </a>
          <a href={REPO} className="flex items-center gap-2 rounded-full border border-line px-5 py-2.5 text-sm font-medium text-text transition-colors hover:border-faint">
            <GitHubIcon className="h-4 w-4" /> View on GitHub
          </a>
        </div>
      </header>

      <HeroPreview />

      <main className="mx-auto max-w-[76rem] px-6">
        {/* Install */}
        <section id="install" className="scroll-mt-24 pt-28">
          <div className="grid items-center gap-10 md:grid-cols-[1fr_1.35fr]">
            <div>
              <SectionLabel>Install</SectionLabel>
              <h2 className="mt-4 font-serif text-[2.75rem] leading-[1.02] tracking-[-0.02em]">One line in Terminal.</h2>
              <p className="mt-4 max-w-[26rem] leading-relaxed text-muted">
                Paste it in and Lull downloads, moves itself to Applications and
                opens. Run it again whenever you want to update.
              </p>
              <ul className="mt-6 flex flex-col gap-2 text-sm text-muted">
                {REQUIREMENTS.map((r) => (
                  <li key={r} className="flex items-center gap-2.5">
                    <span className="h-1 w-1 rounded-full bg-faint" />
                    {r}
                  </li>
                ))}
              </ul>
              <p className="mt-6 text-sm text-faint">
                Curious what it runs?{" "}
                <a href={`${REPO}/blob/main/install.sh`} className="text-muted underline underline-offset-4 hover:text-text">Read the script</a>.
              </p>
            </div>
            <Terminal />
          </div>
        </section>

        {/* Styles */}
        <section id="styles" className="scroll-mt-24 pt-32">
          <SectionLabel>Styles · New in {VERSION}</SectionLabel>
          <div className="mb-10 mt-4 flex flex-col gap-4 md:flex-row md:items-end md:justify-between">
            <h2 className="max-w-[34rem] font-serif text-[2.75rem] leading-[1.02] tracking-[-0.02em]">
              Six styles. Every palette fits every one.
            </h2>
            <p className="max-w-[24rem] leading-relaxed text-muted">
              Pick a style in the menu bar, then a palette from its submenu.
              The colours carry over when you switch.
            </p>
          </div>
          <Styles />
        </section>

        {/* Features */}
        <section id="features" className="scroll-mt-24 pt-32">
          <SectionLabel>Features</SectionLabel>
          <h2 className="mb-10 mt-4 max-w-[34rem] font-serif text-[2.75rem] leading-[1.02] tracking-[-0.02em]">
            Small app, quietly doing a lot.
          </h2>
          <Features />
        </section>

        {/* Closing */}
        <section className="py-32 text-center">
          <h2 className="font-serif text-[2.75rem] leading-[1.02] tracking-[-0.02em]">Give your desktop a pulse.</h2>
          <div className="mt-8 flex justify-center">
            <a href="#install" className="rounded-full bg-ink px-5 py-2.5 text-sm font-semibold text-paper transition-transform active:scale-[0.97]">
              Install Lull
            </a>
          </div>
        </section>
      </main>

      <footer className="border-t border-line">
        <div className="mx-auto flex max-w-[76rem] flex-col gap-6 px-6 py-10 text-sm text-faint sm:flex-row sm:justify-between">
          <div>
            <div className="flex items-center gap-2 font-semibold text-text">
              <Image src="/icon.png" alt="" width={22} height={22} />
              <span className="font-serif text-[1.25rem] font-normal italic leading-none">lull</span>
              <span className="font-normal text-faint">{VERSION}</span>
            </div>
            <p className="mt-2 max-w-[28rem] leading-relaxed">
              Shaders adapted from Grainient, Aurora, Soft Aurora, Orb and Gradient Blinds by{" "}
              <a href="https://reactbits.dev/backgrounds" className="underline underline-offset-4 hover:text-muted">React Bits</a>.
              Fonts from Google Fonts.
            </p>
          </div>
          <div className="sm:text-right">
            <p>
              Made by{" "}
              <a href={AUTHOR.url} className="text-muted underline underline-offset-4 hover:text-text">{AUTHOR.name}</a>
            </p>
            <p className="mt-2">
              <a href={REPO} className="hover:text-muted">Source on GitHub</a>
            </p>
          </div>
        </div>
      </footer>
    </div>
  );
}

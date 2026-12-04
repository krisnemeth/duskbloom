import Image from "next/image";
import ContactForm from "./components/ContactForm";
import CopyCommand from "./components/CopyCommand";
import Features from "./components/Features";
import Footer from "./components/Footer";
import Overview from "./components/Overview";
import Showcase from "./components/Showcase";
import Terminal from "./components/Terminal";
import Navbar from "./components/Navbar";
import { DownloadIcon, GitHubIcon } from "./components/icons";
import { AUTHOR, DOWNLOAD, REPO, REQUIREMENTS } from "./content";

const STEPS = [
  { title: "Copy the command", body: "From the top of this page, or the Terminal window here." },
  { title: "Paste it into Terminal", body: "Press Return. Lull downloads, moves itself to Applications and opens." },
  { title: "Pick a style", body: "Click Lull's icon in the menu bar, choose a style, then a palette." },
];

function SectionLabel({ children }: { children: React.ReactNode }) {
  return <div className="text-xs font-medium uppercase tracking-[0.2em] text-faint">{children}</div>;
}

function SectionHeading({ label, title, id, className = "" }: { label: string; title: string; id?: string; className?: string }) {
  return (
    <>
      <SectionLabel>{label}</SectionLabel>
      <h2 id={id} className={`mb-10 mt-4 max-w-[36rem] font-serif text-[2.75rem] leading-[1.02] tracking-[-0.02em] ${className}`}>{title}</h2>
    </>
  );
}

export default function Home() {
  return (
    <div className="min-h-screen">
      <Navbar />

      {/* Hero: what it is, and the one thing to do */}
      <header id="top" className="mx-auto max-w-[calc(52rem+16px)] px-6 pb-4 pt-24 text-center sm:pt-28">
        <Image
          src="/icon.png"
          alt="Lull's icon"
          width={112}
          height={112}
          priority
          className="mx-auto mb-6 size-20 drop-shadow-[0_14px_28px_rgb(13_14_16/0.28)] sm:size-24"
        />
        <h1 className="font-serif text-[3.25rem] leading-[0.98] tracking-[-0.025em] sm:text-[5.25rem]">
          A quiet moment, <em className="whitespace-nowrap italic">on loop.</em>
        </h1>
        <p className="mx-auto mt-5 max-w-[36rem] text-[1.0625rem] leading-relaxed text-muted">
          A tiny native animated wallpaper app in your menu bar, it runs on
          Metal and rests the moment you can&apos;t see it.
        </p>
        <div className="mt-8">
          <CopyCommand />
          <p className="mt-4 flex flex-wrap items-center justify-center gap-x-3 gap-y-2 text-sm text-faint">
            <span>Paste it into Terminal to install, or</span>
            <a href={DOWNLOAD} className="flex items-center gap-1.5 rounded-full border border-line bg-panel px-3.5 py-1.5 font-medium text-text transition-colors hover:border-faint">
              <DownloadIcon className="size-3.5" /> Download for Mac
            </a>
          </p>
          <a href={REPO} className="mx-auto mt-4 flex w-fit items-center gap-1.5 text-sm text-muted hover:text-text">
            <GitHubIcon className="h-3.5 w-3.5" /> View on GitHub
          </a>
        </div>
      </header>

      <Showcase />

      <main className="mx-auto max-w-[76rem] px-6">
        {/* Overview: what you get */}
        <section id="overview" className="scroll-mt-24 pt-32">
          <SectionHeading label="Overview" title="A living wallpaper, near limitless variations." />
          <Overview />
        </section>

        {/* Installation: how */}
        <section id="installation" className="scroll-mt-24 pt-32">
          <div className="grid gap-12 md:grid-cols-[1fr_1.35fr]">
            <div>
              <SectionLabel>Installation</SectionLabel>
              <h2 className="mt-4 font-serif text-[2.75rem] leading-[1.02] tracking-[-0.02em]">Three steps, one line.</h2>
              <ol className="mt-8 flex flex-col gap-6">
                {STEPS.map((step, i) => (
                  <li key={step.title} className="flex gap-4">
                    <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-full border border-line font-mono text-xs text-muted">{i + 1}</span>
                    <div>
                      <div className="font-semibold tracking-[-0.01em]">{step.title}</div>
                      <p className="mt-1 text-[0.9375rem] leading-relaxed text-muted">{step.body}</p>
                    </div>
                  </li>
                ))}
              </ol>
              <p className="mt-8 text-sm leading-relaxed text-faint">
                Needs {REQUIREMENTS.slice(0, 2).join(" and ")}. Run the command again to update.{" "}
                <a href={`${REPO}/blob/main/install.sh`} className="text-muted underline underline-offset-4 hover:text-text">Read the script</a>.
              </p>
              <p className="mt-3 text-sm leading-relaxed text-faint">
                Rather download it?{" "}
                <a href={DOWNLOAD} className="text-muted underline underline-offset-4 hover:text-text">Get Lull.dmg</a>,
                open it and drag Lull into Applications. It isn&apos;t notarised by Apple yet,
                so the first time macOS will stop it: open System Settings, then Privacy &amp;
                Security, and click Open Anyway.
              </p>
            </div>
            <Terminal />
          </div>
        </section>

        {/* Features: how it behaves */}
        <section id="features" className="scroll-mt-24 pt-32">
          {/* From tablets up, the whole section fits on screen when the nav
              brings it in: 95dvh, less the navbar (61px) and the 24px gap
              above the content. */}
          <div className="md:flex md:h-[calc(95dvh-85px)] md:min-h-[38rem] md:flex-col">
            <SectionHeading label="Features" title="Small app, quietly doing a lot." className="short:mb-6 short:mt-3 short:text-[2.25rem]" />
            <Features />
          </div>
        </section>

        {/* About, with a way to get in touch beside it. Tall enough that,
            as the last section, it can still scroll up to sit under the
            navbar. */}
        <section id="about" className="min-h-[calc(100vh-40px)] scroll-mt-24 py-32">
          <div className="grid gap-6 md:grid-cols-[minmax(0,1fr)_minmax(0,1fr)]">
            {/* Who's behind it */}
            <div className="flex flex-col rounded-2xl border border-line bg-panel/60 p-6 shadow-[0_1px_2px_rgb(13_14_16/0.04),0_16px_40px_-28px_rgb(13_14_16/0.18)] sm:p-8">
              <SectionLabel>About</SectionLabel>
              <div className="mt-5 flex items-center gap-4">
                {AUTHOR.photo ? (
                  <Image src={AUTHOR.photo} alt={AUTHOR.name} width={64} height={64} className="size-16 shrink-0 rounded-full object-cover" />
                ) : (
                  <div aria-hidden className="flex size-16 shrink-0 items-center justify-center rounded-full border border-line bg-paper font-serif text-2xl italic text-muted">
                    {AUTHOR.name.split(" ").map((part) => part[0]).join("")}
                  </div>
                )}
                <h2 className="font-serif text-[2.25rem] leading-[1.05] tracking-[-0.02em] sm:text-[2.75rem]">Hi, I&apos;m {AUTHOR.name}.</h2>
              </div>
              <div className="mt-6 flex max-w-[32rem] flex-col gap-4 leading-relaxed text-muted">
                <p>
                  I&apos;m a software developer and designer. Lull started with the animated
                  gradient on my portfolio: I wanted it behind my own desktop too,
                  without a browser tab running all day.
                </p>
                <p>
                  So I ported it to Metal and wrapped it in a menu bar app. It&apos;s
                  my first native Mac app, and it&apos;s free.
                </p>
                <p className="text-text">
                  I&apos;d love to hear from you: what you think of it, a palette
                  or style you&apos;d like, a bug, or just hello. Every message
                  comes straight to me, and I read them all.
                </p>
              </div>
              <div className="mt-auto flex flex-wrap gap-3 pt-8">
                <a href={AUTHOR.github} className="flex items-center gap-2 rounded-full bg-ink px-5 py-2.5 text-sm font-semibold text-paper transition-transform active:scale-[0.97]">
                  <GitHubIcon className="h-4 w-4" /> GitHub
                </a>
                {AUTHOR.portfolio ? (
                  <a href={AUTHOR.portfolio} className="rounded-full border border-line px-5 py-2.5 text-sm font-medium text-text transition-colors hover:border-faint">
                    Portfolio
                  </a>
                ) : (
                  <span className="rounded-full border border-dashed border-line px-5 py-2.5 text-sm text-faint" title="New domain coming soon">
                    Portfolio · soon
                  </span>
                )}
              </div>
            </div>

            {/* Say hello */}
            <div className="rounded-2xl border border-line bg-panel p-6 shadow-[0_1px_2px_rgb(13_14_16/0.04),0_16px_40px_-24px_rgb(13_14_16/0.18)] sm:p-8">
              <h3 className="font-serif text-[2rem] leading-tight tracking-[-0.01em]">Say hello.</h3>
              <p className="mb-6 mt-1 text-sm text-muted">Your name, your email and a few words is all it takes.</p>
              <ContactForm />
            </div>
          </div>
        </section>
      </main>

      <Footer />
    </div>
  );
}

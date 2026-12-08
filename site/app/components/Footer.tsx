import Image from "next/image";
import Link from "next/link";
import { AUTHOR } from "../content";
import IconCredit from "./IconCredit";

// The copyright year. Cached, so pages still prerender; it's refreshed
// when the cache is, well within any new year.
async function Year() {
  "use cache";
  return new Date().getFullYear();
}

export default function Footer() {
  return (
    <footer className="border-t border-line">
      <div className="mx-auto flex max-w-[76rem] flex-col items-center gap-3 px-6 py-8 text-sm text-faint sm:flex-row sm:justify-between">
        <Link href="/" className="flex items-center gap-2 text-text">
          <Image src="/icon.png" alt="" width={22} height={22} />
          <span className="font-serif text-[1.25rem] italic leading-none">lull</span>
        </Link>
        <p className="flex flex-wrap items-center justify-center gap-x-3 gap-y-1">
          <Link href="/changelog" className="text-muted hover:text-text">Changelog</Link>
          <span aria-hidden>·</span>
          <span>
            © <Year /> · Built by{" "}
            <a href={AUTHOR.github} target="_blank" rel="noopener noreferrer" className="text-muted hover:text-text">{AUTHOR.name}</a>
          </span>
          <IconCredit />
        </p>
      </div>
    </footer>
  );
}

import type { Metadata, Viewport } from "next";
import { Bebas_Neue, Geist, Geist_Mono, Instrument_Serif } from "next/font/google";
import "./globals.css";

const sans = Geist({ variable: "--font-geist-sans", subsets: ["latin"] });
const mono = Geist_Mono({ variable: "--font-geist-mono", subsets: ["latin"] });
// Two of the fonts the app itself bundles.
const serif = Instrument_Serif({ variable: "--font-serif", subsets: ["latin"], weight: "400", style: ["normal", "italic"] });
const bebas = Bebas_Neue({ variable: "--font-bebas", subsets: ["latin"], weight: "400" });

export const metadata: Metadata = {
  title: "Lull: animated gradient wallpapers for your Mac",
  description:
    "A tiny native menu-bar app that turns your desktop into slowly shifting light: gradients, auroras, an orb. Free, Metal-powered, and it stops the moment you can't see it.",
  openGraph: {
    title: "Lull: animated gradient wallpapers for your Mac",
    description: "A tiny native menu-bar app that turns your desktop into slowly shifting light.",
    images: ["/videos/showcase/grainient.jpg"],
  },
};

export const viewport: Viewport = {
  themeColor: [
    { media: "(prefers-color-scheme: light)", color: "#f9fafb" },
    { media: "(prefers-color-scheme: dark)", color: "#0d0e10" },
  ],
  colorScheme: "light dark",
};

// Runs before first paint, so the page never flashes the wrong theme: a
// saved choice wins, otherwise the system setting.
const themeScript = `try{var t=localStorage.getItem("theme");document.documentElement.classList.toggle("dark",t?t==="dark":matchMedia("(prefers-color-scheme: dark)").matches)}catch(e){}`;

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html
      lang="en"
      className={`${sans.variable} ${mono.variable} ${serif.variable} ${bebas.variable} antialiased`}
      suppressHydrationWarning
    >
      <head>
        <script dangerouslySetInnerHTML={{ __html: themeScript }} />
      </head>
      <body>{children}</body>
    </html>
  );
}

import type { Metadata, Viewport } from "next";
import { Bebas_Neue, Geist, Geist_Mono, Instrument_Serif } from "next/font/google";
import "./globals.css";

const sans = Geist({ variable: "--font-geist-sans", subsets: ["latin"] });
const mono = Geist_Mono({ variable: "--font-geist-mono", subsets: ["latin"] });
// Two of the fonts the app itself bundles.
const serif = Instrument_Serif({ variable: "--font-serif", subsets: ["latin"], weight: "400", style: ["normal", "italic"] });
const bebas = Bebas_Neue({ variable: "--font-bebas", subsets: ["latin"], weight: "400" });

export const metadata: Metadata = {
  title: "Drift: animated gradient wallpapers for your Mac",
  description:
    "A tiny native menu-bar app that turns your desktop into a slowly shifting, grainy gradient. Free, Metal-powered, and it stops the moment you can't see it.",
  openGraph: {
    title: "Drift: animated gradient wallpapers for your Mac",
    description: "A tiny native menu-bar app that turns your desktop into a slowly shifting gradient.",
    images: ["/videos/wisteria-disco.jpg"],
  },
};

export const viewport: Viewport = { themeColor: "#0b0a0f", colorScheme: "dark" };

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html lang="en" className={`${sans.variable} ${mono.variable} ${serif.variable} ${bebas.variable} antialiased`}>
      <body>{children}</body>
    </html>
  );
}

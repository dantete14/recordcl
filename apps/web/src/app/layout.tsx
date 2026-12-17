import type { Metadata, Viewport } from "next";
import { Inter, Oswald } from "next/font/google";
import "./globals.css";

const display = Oswald({ variable: "--font-display", subsets: ["latin"], weight: ["500", "700"] });
const body = Inter({ variable: "--font-body", subsets: ["latin"] });

export const metadata: Metadata = {
  title: { default: "RecordCL · Récords de deportes de combate en Chile", template: "%s · RecordCL" },
  description: "Récords verificados de Boxeo, Kickboxing, MMA y Muay Thai en Chile. Peleas parejas, datos transparentes.",
  applicationName: "RecordCL",
  appleWebApp: { capable: true, title: "RecordCL", statusBarStyle: "black-translucent" },
};

export const viewport: Viewport = {
  themeColor: "#0b0b0f",
  width: "device-width",
  initialScale: 1,
  viewportFit: "cover",
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html lang="es-CL" className={`${display.variable} ${body.variable} h-full antialiased`}>
      <body className="min-h-full bg-bg text-fg">{children}</body>
    </html>
  );
}

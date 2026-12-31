import type { Metadata, Viewport } from "next";
import "./globals.css";
import { GuardXProvider } from "@/hooks/use-guardx-context";
import { AppShell } from "@/components/AppShell";

export const metadata: Metadata = {
  title: "GuardX — Intelligence that protects",
  description:
    "AI-powered personal safety, intelligent navigation, and multi-layer emergency coordination ecosystem.",
  manifest: "/manifest.json",
  icons: {
    icon: "/icons/guardx-shield.svg",
    apple: "/icons/guardx-shield.svg",
  },
};

export const viewport: Viewport = {
  themeColor: "#00E5FF",
  width: "device-width",
  initialScale: 1,
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en" className="dark" suppressHydrationWarning>
      <head>
        <link rel="preconnect" href="https://fonts.googleapis.com" />
        <link rel="preconnect" href="https://fonts.gstatic.com" crossOrigin="anonymous" />
        <link
          href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@600;700&display=swap"
          rel="stylesheet"
        />
        <link href="https://fonts.googleapis.com/css2?family=Rubik:wght@400;500&display=swap" rel="stylesheet" />
        <link href="https://fonts.googleapis.com/css2?family=Spline+Sans+Mono:wght@500&display=swap" rel="stylesheet" />
        <link
          href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:wght,FILL@100..700,0..1&display=block"
          rel="stylesheet"
        />
      </head>
      <body className="bg-light-background text-light-on-background dark:bg-dark-background dark:text-dark-on-background font-body antialiased">
        <GuardXProvider>
          <AppShell>{children}</AppShell>
        </GuardXProvider>
      </body>
    </html>
  );
}

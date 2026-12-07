import type { Metadata } from "next";
import { Merriweather_Sans, Poppins } from "next/font/google";
import { Toaster } from "sonner";
import { AuthProvider } from "@/lib/auth/AuthProvider";
import "./globals.css";

const poppins = Poppins({
  subsets: ["latin"],
  weight: ["300", "400", "500", "600", "700"],
  variable: "--font-poppins",
});

const merriweather = Merriweather_Sans({
  subsets: ["latin"],
  weight: ["700"],
  variable: "--font-merriweather",
});

export const metadata: Metadata = {
  title: "WineShare — Back-office",
  robots: { index: false, follow: false },
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="fr" className={`${poppins.variable} ${merriweather.variable}`}>
      <body>
        <AuthProvider>{children}</AuthProvider>
        <Toaster position="top-right" richColors closeButton />
      </body>
    </html>
  );
}

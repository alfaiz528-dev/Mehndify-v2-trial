import type { Config } from "tailwindcss";

// Mehndify design tokens
// Palette is intentionally restrained: forest green (primary), champagne
// (secondary/gold used sparingly), warm ivory (background), henna brown
// (accent, echoes the pigment itself). Gold/champagne is a highlight color,
// never a fill color — reserve it for badges, dividers, and focus states.
const config: Config = {
  darkMode: "class",
  content: [
    "./src/app/**/*.{ts,tsx}",
    "./src/components/**/*.{ts,tsx}",
  ],
  theme: {
    extend: {
      colors: {
        forest: {
          DEFAULT: "#2E3A34",
          50: "#EDF0EE",
          100: "#D8DFDB",
          300: "#7E948A",
          500: "#3E4D45",
          700: "#2E3A34",
          900: "#1B221E",
        },
        champagne: {
          DEFAULT: "#C8B28A",
          100: "#F3EEE3",
          300: "#DFCEAE",
          500: "#C8B28A",
          700: "#A88F62",
        },
        ivory: {
          DEFAULT: "#FCFBF8",
          dark: "#F4F1E9",
        },
        henna: {
          DEFAULT: "#8F6A4F",
          light: "#A88264",
          dark: "#6E4F39",
        },
        ink: "#222222",
      },
      fontFamily: {
        // Display: a warm, low-contrast serif for headlines — mirrors the
        // organic line quality of henna work without being a "wedding" font.
        display: ["var(--font-fraunces)", "serif"],
        // Body: a humanist sans for legibility at small sizes.
        body: ["var(--font-inter)", "sans-serif"],
        // Utility: for labels, prices, timestamps — slightly condensed.
        mono: ["var(--font-jetbrains)", "monospace"],
      },
      borderRadius: {
        xl: "1rem",
        "2xl": "1.5rem",
        "3xl": "2rem",
      },
      boxShadow: {
        card: "0 1px 2px rgba(34,34,34,0.04), 0 8px 24px -8px rgba(46,58,52,0.12)",
        "card-hover": "0 4px 8px rgba(34,34,34,0.06), 0 24px 48px -12px rgba(46,58,52,0.22)",
        gold: "0 0 0 1px rgba(200,178,138,0.4)",
      },
      keyframes: {
        "fade-up": {
          "0%": { opacity: "0", transform: "translateY(12px)" },
          "100%": { opacity: "1", transform: "translateY(0)" },
        },
        shimmer: {
          "0%": { backgroundPosition: "-200% 0" },
          "100%": { backgroundPosition: "200% 0" },
        },
      },
      animation: {
        "fade-up": "fade-up 0.6s cubic-bezier(0.16, 1, 0.3, 1) forwards",
        shimmer: "shimmer 2s linear infinite",
      },
      transitionTimingFunction: {
        premium: "cubic-bezier(0.16, 1, 0.3, 1)",
      },
    },
  },
  plugins: [require("tailwindcss-animate")],
};

export default config;

// Tailwind v3 config. Tokens mirror the Flutter design system (MoColors)
// so the LiveView storefront matches the original visual language.
module.exports = {
  content: [
    "./js/**/*.js",
    "../lib/myoning_api_web.ex",
    "../lib/myoning_api_web/**/*.*ex",
    "../lib/myoning_api_web/**/*.heex"
  ],
  theme: {
    extend: {
      colors: {
        cream: "#FBF9F5",
        "cream-soft": "#F5F1E8",
        caramel: "#C08A4F",
        "caramel-dark": "#9A6E3F",
        "caramel-soft": "#F5E1C8",
        ink: "#2A2A2A",
        "ink-soft": "#5A5A5A",
        "ink-muted": "#888888",
        "mo-border": "#E8E0D3",
        "mo-border-soft": "#F0E9DC",
        "success-bg": "#D9FDD3",
        "success-ink": "#1A5D2C",
        "warn-bg": "#FFF3CD",
        "warn-ink": "#6B4F00",
        "danger-bg": "#FCE4E0",
        "danger-ink": "#A33020",
        star: "#E8A53C",
        wa: "#25D366",
        "wa-dark": "#1FB855"
      },
      fontFamily: {
        display: ["Fraunces", "ui-serif", "Georgia", "serif"],
        sans: ["Inter", "ui-sans-serif", "system-ui", "sans-serif"]
      }
    }
  },
  plugins: []
};

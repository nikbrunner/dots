import { defineConfig } from "vite-plus";

export default defineConfig({
  test: {
    include: [
      "home/shared/.agents/hooks/**/*.test.ts",
      "home/shared/.claude/hooks/**/*.test.ts",
      "home/shared/.codex/hooks/**/*.test.ts",
      "home/shared/.pi/agent/extensions/tests/**/*.test.ts",
    ],
  },
  lint: {
    options: {
      typeAware: true,
      typeCheck: true,
    },
  },
  fmt: {
    proseWrap: "always",
    ignorePatterns: [
      ".agents/**",
      ".claude/**",
      "home/shared/.agents/.skill-lock.json",
      "home/shared/.pi/agent/extensions/**",
      "docs/**",
      "install/**",
      "home/linux/**",
      "home/macos/**",
      "home/shared/.config/**",
      "home/shared/.local/**",
      // A file inside an ignored folder cannot be re-included, so the folders come first
      "!**/",
      "!**/*.md",
      "**/skills/*/**",
      "!**/skills/{nbr,repo}-*/**",
    ],
  },
});

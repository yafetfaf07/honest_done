import { Moon01Icon, Sun01Icon } from "@hugeicons/core-free-icons";
import { HugeiconsIcon } from "@hugeicons/react";
import { useTheme } from "next-themes";
import { Button } from "~/components/ui/button";

export function ThemeToggle() {
  const { resolvedTheme, setTheme } = useTheme();
  const isDark = resolvedTheme !== "light";

  return (
    <Button type="button" variant="ghost" size="icon-sm" aria-label={`Switch to ${isDark ? "light" : "dark"} theme`} onClick={() => setTheme(isDark ? "light" : "dark")}>
      <HugeiconsIcon icon={isDark ? Sun01Icon : Moon01Icon} strokeWidth={1.8} aria-hidden="true" />
    </Button>
  );
}
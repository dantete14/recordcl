import { cn } from "@/lib/utils";
import type { ComponentProps } from "react";

const tones = {
  neutral: "bg-surface-2 text-muted border-line",
  red: "bg-red/15 text-red border-red/30",
  blue: "bg-blue/15 text-blue border-blue/30",
  gold: "bg-gold/15 text-gold border-gold/30",
  ok: "bg-ok/15 text-ok border-ok/30",
} as const;

export function Badge({ tone = "neutral", className, ...props }: ComponentProps<"span"> & { tone?: keyof typeof tones }) {
  return (
    <span
      className={cn("inline-flex items-center gap-1 rounded-full border px-2 py-0.5 text-xs font-medium", tones[tone], className)}
      {...props}
    />
  );
}

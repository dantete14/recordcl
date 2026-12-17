import { cn } from "@/lib/utils";
import Link from "next/link";
import type { ComponentProps } from "react";

const variants = {
  primary: "bg-red text-white hover:brightness-110",
  secondary: "bg-surface-2 text-fg border border-line hover:bg-surface",
  ghost: "text-fg hover:bg-surface-2",
  gold: "bg-gold text-black hover:brightness-110",
} as const;

type Variant = keyof typeof variants;
const base = "tap inline-flex items-center justify-center gap-2 rounded-xl px-4 font-semibold transition disabled:opacity-50 disabled:pointer-events-none";

export function Button({ variant = "primary", className, ...props }: ComponentProps<"button"> & { variant?: Variant }) {
  return <button className={cn(base, variants[variant], className)} {...props} />;
}

export function ButtonLink({ variant = "primary", className, ...props }: ComponentProps<typeof Link> & { variant?: Variant }) {
  return <Link className={cn(base, variants[variant], className)} {...props} />;
}

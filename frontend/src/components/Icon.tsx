import React from "react";
import { cn } from "@/lib/utils";

interface IconProps {
  name: string;
  className?: string;
  filled?: boolean;
  ariaLabel?: string;
}

export function Icon({ name, className, filled = false, ariaLabel }: IconProps) {
  return (
    <span
      className={cn("material-symbols-outlined select-none", filled && "filled", className)}
      aria-hidden={!ariaLabel}
      aria-label={ariaLabel}
    >
      {name}
    </span>
  );
}

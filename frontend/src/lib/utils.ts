export function cn(...classes: Array<string | false | null | undefined>): string {
  return classes.filter(Boolean).join(" ");
}

export function formatDuration(seconds: number): string {
  const mins = Math.floor(seconds / 60);
  const secs = seconds % 60;
  return `${String(mins).padStart(2, "0")}:${String(secs).padStart(2, "0")}`;
}

export function validateEmail(email: string): boolean {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email.trim());
}

export function validatePhone(phone: string): boolean {
  return /^[+]?[\d\s\-()]{7,20}$/.test(phone.trim());
}

export function scoreToTone(score: number): {
  label: string;
  textClass: string;
  badgeClass: string;
  barClass: string;
} {
  if (score >= 80) {
    return {
      label: "Low Risk",
      textClass: "text-electric-cyan",
      badgeClass: "bg-safe-container/70 text-on-safe-container border-safe/40",
      barClass: "bg-gradient-to-r from-safe to-teal-accent",
    };
  }
  if (score >= 65) {
    return {
      label: "Moderate",
      textClass: "text-caution",
      badgeClass: "bg-caution-container/70 text-on-caution-container border-caution/40",
      barClass: "bg-caution",
    };
  }
  return {
    label: "Elevated",
    textClass: "text-emergency",
    badgeClass: "bg-emergency-container/70 text-on-emergency-container border-emergency/40",
    barClass: "bg-emergency",
  };
}

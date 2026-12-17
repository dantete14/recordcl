/** Fechas en zona America/Santiago con formato DD-MM-AAAA. */
export const TIME_ZONE = "America/Santiago";

function parts(date: Date | string, withTime: boolean) {
  const d = typeof date === "string" ? new Date(date) : date;
  const fmt = new Intl.DateTimeFormat("es-CL", {
    timeZone: TIME_ZONE,
    day: "2-digit",
    month: "2-digit",
    year: "numeric",
    ...(withTime ? { hour: "2-digit", minute: "2-digit", hourCycle: "h23" as const } : {}),
  });
  const p = Object.fromEntries(fmt.formatToParts(d).map((x) => [x.type, x.value]));
  return p as Record<string, string>;
}

export function formatDate(date: Date | string): string {
  const p = parts(date, false);
  return `${p.day}-${p.month}-${p.year}`;
}

export function formatDateTime(date: Date | string): string {
  const p = parts(date, true);
  return `${p.day}-${p.month}-${p.year} ${p.hour}:${p.minute}`;
}

/** Edad en años cumplidos, calculada en la zona de Chile. `birthDate` en formato AAAA-MM-DD. */
export function ageFrom(birthDate: string, now: Date = new Date()): number {
  const [by, bm, bd] = birthDate.split("-").map(Number) as [number, number, number];
  const p = parts(now, false);
  const y = Number(p.year), m = Number(p.month), d = Number(p.day);
  let age = y - by;
  if (m < bm || (m === bm && d < bd)) age--;
  return age;
}

/** "hoy", "hace 1 día", "hace 12 días" */
export function daysAgoLabel(date: Date | string, now: Date = new Date()): string {
  const d = typeof date === "string" ? new Date(date) : date;
  const days = Math.floor((now.getTime() - d.getTime()) / 86_400_000);
  if (days <= 0) return "hoy";
  return days === 1 ? "hace 1 día" : `hace ${days} días`;
}

/**
 * RUT chileno: validación con dígito verificador (módulo 11) y formato 12.345.678-9.
 */

/** Deja solo dígitos y K (mayúscula). */
export function cleanRut(input: string): string {
  return input.replace(/[^0-9kK]/g, "").toUpperCase();
}

/** Calcula el dígito verificador ("0"-"9" o "K") para el cuerpo numérico. */
export function computeDv(body: string): string {
  if (!/^\d+$/.test(body)) throw new Error("El cuerpo del RUT debe ser numérico");
  let sum = 0;
  let factor = 2;
  for (let i = body.length - 1; i >= 0; i--) {
    sum += Number(body[i]) * factor;
    factor = factor === 7 ? 2 : factor + 1;
  }
  const r = 11 - (sum % 11);
  if (r === 11) return "0";
  if (r === 10) return "K";
  return String(r);
}

export type RutCheck =
  | { valid: true; normalized: string; formatted: string }
  | { valid: false; reason: "vacio" | "formato" | "largo" | "dv" };

/** Valida un RUT. `normalized` es "12345678-9" (sin puntos), apto para guardar. */
export function validateRut(input: string): RutCheck {
  const clean = cleanRut(input);
  if (clean.length === 0) return { valid: false, reason: "vacio" };
  if (!/^\d+[0-9K]$/.test(clean)) return { valid: false, reason: "formato" };
  const body = clean.slice(0, -1).replace(/^0+/, "");
  const dv = clean.slice(-1);
  // Cuerpos válidos en la práctica: 1.000.000 a 99.999.999 (7-8 dígitos).
  if (body.length < 7 || body.length > 8) return { valid: false, reason: "largo" };
  if (computeDv(body) !== dv) return { valid: false, reason: "dv" };
  return { valid: true, normalized: `${body}-${dv}`, formatted: formatRutParts(body, dv) };
}

function formatRutParts(body: string, dv: string): string {
  return `${body.replace(/\B(?=(\d{3})+(?!\d))/g, ".")}-${dv}`;
}

/**
 * Formatea mientras el usuario escribe (no valida): "123456789" -> "12.345.678-9".
 */
export function formatRut(input: string): string {
  const clean = cleanRut(input).slice(0, 9);
  if (clean.length <= 1) return clean;
  return formatRutParts(clean.slice(0, -1), clean.slice(-1));
}

export const RUT_ERROR_MESSAGES: Record<Exclude<RutCheck, { valid: true }>["reason"], string> = {
  vacio: "Ingresa tu RUT.",
  formato: "El RUT solo puede tener números y, al final, un número o la letra K.",
  largo: "El RUT parece incompleto. Revisa que tenga todos sus números.",
  dv: "El dígito verificador no coincide. Revisa que esté bien escrito.",
};

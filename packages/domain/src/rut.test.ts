import { describe, expect, it } from "vitest";
import { computeDv, formatRut, validateRut } from "./rut";

describe("computeDv", () => {
  it.each([
    ["12345678", "5"],
    ["11111111", "1"],
    ["76086428", "5"],
    ["10000013", "K"],
    ["7000000", "8"],
    ["30686957", "4"],
  ])("%s -> %s", (body, dv) => expect(computeDv(body)).toBe(dv));
});

describe("validateRut", () => {
  it("acepta con puntos y guión", () => {
    expect(validateRut("12.345.678-5")).toEqual({ valid: true, normalized: "12345678-5", formatted: "12.345.678-5" });
  });
  it("acepta sin formato y k minúscula", () => {
    const r = validateRut("10000013k");
    expect(r.valid && r.normalized).toBe("10000013-K");
  });
  it("acepta 7 dígitos", () => {
    const r = validateRut("7.000.000-8");
    expect(r.valid && r.formatted).toBe("7.000.000-8");
  });
  it("rechaza DV incorrecto", () => expect(validateRut("12.345.678-9")).toEqual({ valid: false, reason: "dv" }));
  it("rechaza vacío", () => expect(validateRut("  ")).toEqual({ valid: false, reason: "vacio" }));
  it("rechaza K en medio", () => expect(validateRut("12K45678-5")).toEqual({ valid: false, reason: "formato" }));
  it("rechaza demasiado corto", () => expect(validateRut("1234-3")).toEqual({ valid: false, reason: "largo" }));
  it("ignora ceros a la izquierda", () => {
    const r = validateRut("012.345.678-5");
    expect(r.valid && r.normalized).toBe("12345678-5");
  });
});

describe("formatRut", () => {
  it("formatea mientras se escribe", () => {
    expect(formatRut("1")).toBe("1");
    expect(formatRut("123")).toBe("12-3");
    expect(formatRut("123456785")).toBe("12.345.678-5");
    expect(formatRut("12.345.678-5extra")).toBe("12.345.678-5");
  });
});

import { describe, expect, it } from "vitest";
import { EMPTY_RECORD, formatRecord, formatVerification, winRate } from "./record";
import { ageFrom, formatDate } from "./dates";

describe("record", () => {
  it("formatea V-D-E y NC", () => {
    expect(formatRecord({ ...EMPTY_RECORD, wins: 12, losses: 3 })).toBe("12-3-0");
    expect(formatRecord({ ...EMPTY_RECORD, wins: 1, no_contests: 2 })).toBe("1-0-0 (2 NC)");
  });
  it("muestra verificadas y declaradas", () => {
    expect(formatVerification({ ...EMPTY_RECORD, verified_fights: 8, declared_fights: 7 })).toBe("8 verificadas ✅ · 7 declaradas 📝");
    expect(formatVerification({ ...EMPTY_RECORD, verified_fights: 1 })).toBe("1 verificada ✅");
  });
  it("% victorias excluye NC", () => {
    expect(winRate({ ...EMPTY_RECORD, wins: 3, losses: 1, no_contests: 5 })).toBe(75);
    expect(winRate(EMPTY_RECORD)).toBe(0);
  });
});

describe("dates", () => {
  it("usa hora de Chile (UTC-3 en verano)", () => {
    // 02:00 UTC del 1 de enero = 23:00 del 31-12 en Santiago
    expect(formatDate("2026-01-01T02:00:00Z")).toBe("31-12-2025");
  });
  it("calcula edad", () => {
    expect(ageFrom("2000-12-18", new Date("2026-12-17T15:00:00Z"))).toBe(25);
    expect(ageFrom("2000-12-17", new Date("2026-12-17T15:00:00Z"))).toBe(26);
  });
});

import {createHash} from "node:crypto";

export interface Pricing {
  entryFee: number;
  hourlyFee: number;
  includedMinutes?: number;
}

export function hashCheckinCode(storeId: string, code: string): string {
  return createHash("sha256").update(`${storeId}:${code}`).digest("hex");
}

export function intervalsOverlap(
  firstStart: Date,
  firstEnd: Date,
  secondStart: Date,
  secondEnd: Date,
): boolean {
  return firstStart < secondEnd && firstEnd > secondStart;
}

export function calculateSessionFee(
  startTime: Date,
  endTime: Date,
  people: number,
  pricing: Pricing,
): number {
  if (!Number.isInteger(people) || people <= 0) {
    throw new Error("people must be a positive integer");
  }
  if (pricing.entryFee < 0 || pricing.hourlyFee < 0) {
    throw new Error("pricing must not be negative");
  }

  const includedMinutes = pricing.includedMinutes ?? 120;
  const elapsedMinutes = Math.max(
    0,
    (endTime.getTime() - startTime.getTime()) / 60_000,
  );
  const overtimeHours = Math.max(0, elapsedMinutes - includedMinutes) / 60;
  const amount =
    pricing.entryFee * people + pricing.hourlyFee * overtimeHours * people;
  return Math.round(amount * 100) / 100;
}

import assert from "node:assert/strict";
import test from "node:test";

import {
  calculateSessionFee,
  hashCheckinCode,
  intervalsOverlap,
} from "../domain";

test("two-hour session uses only the fixed entry fee", () => {
  const fee = calculateSessionFee(
    new Date("2026-01-01T10:00:00.000Z"),
    new Date("2026-01-01T12:00:00.000Z"),
    3,
    {entryFee: 30, hourlyFee: 20},
  );
  assert.equal(fee, 90);
});

test("overtime is charged proportionally per person", () => {
  const fee = calculateSessionFee(
    new Date("2026-01-01T10:00:00.000Z"),
    new Date("2026-01-01T13:30:00.000Z"),
    2,
    {entryFee: 30, hourlyFee: 20},
  );
  assert.equal(fee, 120);
});

test("booking intervals reject overlaps but allow touching edges", () => {
  const existingStart = new Date("2026-01-01T10:00:00.000Z");
  const existingEnd = new Date("2026-01-01T12:00:00.000Z");

  assert.equal(
    intervalsOverlap(
      new Date("2026-01-01T11:00:00.000Z"),
      new Date("2026-01-01T13:00:00.000Z"),
      existingStart,
      existingEnd,
    ),
    true,
  );
  assert.equal(
    intervalsOverlap(
      new Date("2026-01-01T12:00:00.000Z"),
      new Date("2026-01-01T14:00:00.000Z"),
      existingStart,
      existingEnd,
    ),
    false,
  );
});

test("check-in codes are scoped to a store and not stored in plaintext", () => {
  const first = hashCheckinCode("store-1", "8888");
  const second = hashCheckinCode("store-2", "8888");

  assert.equal(first.length, 64);
  assert.notEqual(first, "8888");
  assert.notEqual(first, second);
});

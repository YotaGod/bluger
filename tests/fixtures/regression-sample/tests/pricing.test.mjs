import test from "node:test";
import assert from "node:assert/strict";
import { calculateTotal } from "../src/pricing.mjs";

test("applies percentage coupon correctly", () => {
  const total = calculateTotal([{ price: 10000, qty: 2 }], { percent: 10 });
  assert.equal(total, 18000);
});

test("returns full subtotal when coupon is null", () => {
  const total = calculateTotal([{ price: 10000, qty: 2 }], null);
  assert.equal(total, 20000);
});

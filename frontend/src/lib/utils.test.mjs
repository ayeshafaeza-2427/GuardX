import test from "node:test";
import assert from "node:assert/strict";

// Basic contract smoke tests for frontend utility rules
test("GuardX email & phone validation rules", () => {
  const emailRe = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
  const phoneRe = /^[+]?[\d\s\-()]{7,20}$/;
  assert.equal(emailRe.test("maya@guardx.test"), true);
  assert.equal(emailRe.test("invalid-email"), false);
  assert.equal(phoneRe.test("+1 (415) 555-0194"), true);
  assert.equal(phoneRe.test("12"), false);
});

test("GuardX safety score tone boundaries", () => {
  const label = (s) => (s >= 80 ? "Low Risk" : s >= 65 ? "Moderate" : "Elevated");
  assert.equal(label(88), "Low Risk");
  assert.equal(label(70), "Moderate");
  assert.equal(label(45), "Elevated");
});

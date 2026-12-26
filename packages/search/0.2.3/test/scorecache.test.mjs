// `score` and `bodyScore` memoise their row-side work. A cache hit must return
// the same number as a miss, and both must match the values the uncached
// functions produced.
import { test } from "node:test";
import assert from "node:assert/strict";
import { score, bodyScore } from "../src/score.js";

test("score: a repeated call on the same row returns the same number", () => {
  assert.equal(score("Flat ids", "flt"), 15);
  assert.equal(score("Flat ids", "flt"), 15);
  assert.equal(score("Flat ids", "zz"), null);
});

test("bodyScore: a repeated call on the same body returns the same number", () => {
  assert.equal(bodyScore("alpha beta gamma", "bet"), 10);
  assert.equal(bodyScore("alpha beta gamma", "bet"), 10);
  assert.equal(bodyScore("alpha beta gamma", "delta"), null);
});

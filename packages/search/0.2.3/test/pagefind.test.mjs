// The Pagefind provider: id extraction, scoring, truncation, memoised load.

import { test } from "node:test";
import assert from "node:assert/strict";
import { pagefindProvider } from "../src/pagefind.js";

const mod = {
  search: async () => ({
    results: [
      { data: async () => ({ meta: { id: "idea:a" } }) },
      { data: async () => ({ meta: {} }) },
      { data: async () => ({ meta: { id: "idea:b" } }) },
    ],
  }),
};

test("keeps results with an id, scored by index", async () => {
  const p = pagefindProvider(() => Promise.resolve(mod));
  assert.deepEqual(await p.search("x"), [
    { id: "idea:a", score: 50 },
    { id: "idea:b", score: 48 },
  ]);
});

test("limit truncates", async () => {
  const p = pagefindProvider(() => Promise.resolve(mod), 1);
  assert.deepEqual(await p.search("x"), [{ id: "idea:a", score: 1 }]);
});

test("load runs once across searches", async () => {
  let calls = 0;
  const p = pagefindProvider(() => { calls++; return Promise.resolve(mod); });
  await p.search("x");
  await p.search("y");
  assert.equal(calls, 1);
});

// The body provider seam: query eligibility, tag gating, and the merge.

import { test } from "node:test";
import assert from "node:assert/strict";
import { splitQuery } from "../src/tagquery.js";
import { providerText, gateRow, mergeBody } from "../src/body.js";

const rpn = (q) => splitQuery(q).rpn;

test("providerText joins plain words", () => {
  assert.equal(providerText(rpn("window depth")), "window depth");
});

test("providerText is null for OR, NOT and tag-only queries", () => {
  assert.equal(providerText(rpn("window | depth")), null);
  assert.equal(providerText(rpn("window -depth")), null);
  assert.equal(providerText(rpn("tags:draft")), null);
});

test("providerText ignores tag atoms among text", () => {
  assert.equal(providerText(rpn("tags:draft window")), "window");
});

test("gateRow passes everything without a tags clause", () => {
  assert.equal(gateRow(rpn("window"), { id: "a", tags: [] }), true);
});

test("gateRow applies tags clauses", () => {
  const q = rpn("tags:draft window");
  assert.equal(gateRow(q, { id: "a", tags: ["Draft"] }), true);
  assert.equal(gateRow(q, { id: "b", tags: ["final"] }), false);
  assert.equal(gateRow(q, { id: "c" }), false);
});

const rows = new Map(
  [
    { id: "a", tags: ["x"] },
    { id: "b", tags: ["draft"] },
    { id: "c", tags: ["draft"] },
    { id: "d", tags: ["draft"] },
  ].map((r) => [r.id, r]),
);

test("mergeBody de-duplicates, skips unknown ids and marks body rows", () => {
  const out = mergeBody([{ id: "b" }], [{ id: "b", score: 9 }, { id: "zz", score: 8 }, { id: "c", score: 7 }], rows, rpn("w"), 10);
  assert.deepEqual(out.map((h) => h.id), ["b", "c"]);
  assert.equal(out[1].kind, "body");
  assert.equal(out[1].score, 7);
});

test("mergeBody caps at limit and not at null", () => {
  const ph = [{ id: "b", score: 3 }, { id: "c", score: 2 }, { id: "d", score: 1 }];
  assert.equal(mergeBody([{ id: "a" }], ph, rows, rpn("w"), 3).length, 3);
  assert.equal(mergeBody([{ id: "a" }], ph, rows, rpn("w"), null).length, 4);
});

test("mergeBody drops rows failing the tag clauses", () => {
  const out = mergeBody([], [{ id: "a", score: 2 }, { id: "b", score: 1 }], rows, rpn("tags:draft w"), 10);
  assert.deepEqual(out.map((h) => h.id), ["b"]);
});

test("the modal says it is searching note text until the provider answers", async () => {
  const { parseHTML } = await import("linkedom");
  const { wireModal } = await import("../src/modal.js");
  const { setBodyProvider } = await import("../src/body.js");
  const { document, Event } = parseHTML(
    `<!doctype html><body><dialog><input class="rookery-search-input"><ul class="rookery-search-list"></ul><div class="rookery-search-preview"></div></dialog></body>`,
  );
  const prevDocument = globalThis.document;
  globalThis.document = document;
  const dialog = document.querySelector("dialog");
  dialog.showModal = () => { dialog.open = true; };
  const input = dialog.querySelector("input");
  input.select = () => {};
  input.focus = () => {};
  const preview = dialog.querySelector(".rookery-search-preview");
  const ctl = new AbortController();
  const modal = wireModal(dialog, ctl.signal);
  modal.setRows([{ id: "a", name: "alpha", text: "Alpha", tags: [], keywords: [], href: "a.html" }]);

  let resolve;
  setBodyProvider({ search: () => new Promise((r) => { resolve = r; }) });
  try {
    input.value = "zzzz";
    modal.open();
    assert.equal(preview.textContent, "Searching note text…");
    assert.equal(preview.dataset.rookerySearchLoading, "true");
    resolve([]);
    await new Promise((r) => setTimeout(r, 0));
    assert.equal(preview.textContent, "No match found");
    assert.equal(preview.dataset.rookerySearchLoading, undefined);
  } finally {
    setBodyProvider(null);
    ctl.abort();
    globalThis.document = prevDocument;
  }
});

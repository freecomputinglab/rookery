// The body provider seam: an optional asynchronous source of full-text hits
// that the bar and the modal merge in after their synchronous results.
//
// A provider is an object with one method,
// `search(text) -> Promise<Array<{ id, score }>>`, where `text` is the query's
// free text and the ids name the notes whose full text matches every word,
// best first. It never sees a tag clause. Nothing here fetches anything; a
// provider is installed with `setBodyProvider`, and with none installed every
// surface behaves as its synchronous ranking alone.

import { fold } from "./text.js";
import { evalClauses } from "./tagquery.js";

let provider = null;
export const setBodyProvider = (p) => {
  provider = p ?? null;
};
export const getBodyProvider = () => provider;

// The text a provider is asked for, or `null` when the query is not one it can
// answer. A provider matches an AND of words, so a query with an OR or a NOT
// anywhere, or with no text atom at all, is left to the synchronous ranking.
export const providerText = (rpn) => {
  if (rpn.some((tok) => tok.t === "op" && (tok.v === "|" || tok.v === "!"))) return null;
  const words = rpn.filter((tok) => tok.t === "atom" && tok.f === "").map((tok) => tok.v);
  return words.length === 0 ? null : words.join(" ");
};

// Whether `row` passes the query's tag clauses. A text atom is answered as
// matched, so only the `tags:` atoms can reject; the `tags` branch is
// `_resolve`'s in `score.js`.
export const gateRow = (rpn, row) => {
  const tags = (row.tags ?? []).map(fold);
  const res = evalClauses(rpn, (field, value) => {
    if (field === "tags") {
      return {
        matched: value === "" || tags.some((tg) => tg === value || tg.startsWith(value)),
        score: 0,
        tier: "none",
      };
    }
    return { matched: true, score: 0, tier: "body" };
  });
  return res.matched;
};

// `hits` followed by the provider's rows that are new, known and tag-gated, in
// the provider's order, the whole list capped at `limit` (no cap for a
// null or undefined one). `rowsById` maps an id to its row.
export const mergeBody = (hits, providerHits, rowsById, rpn, limit) => {
  const out = [...hits];
  const seen = new Set(hits.map((h) => h.id));
  const cap = limit ?? Infinity;
  for (const ph of providerHits) {
    if (out.length >= cap) break;
    if (seen.has(ph.id)) continue;
    const row = rowsById.get(ph.id);
    if (row === undefined || !gateRow(rpn, row)) continue;
    seen.add(ph.id);
    out.push({ ...row, score: ph.score, kind: "body" });
  }
  return out;
};

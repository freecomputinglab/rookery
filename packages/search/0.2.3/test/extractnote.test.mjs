// `extractNote(doc, pageUrl)` — lifts a note's own body out of its minted
// page (`doc`, as if just parsed by `DOMParser` from a `fetch`), between the
// heading and `footer.idea-footer`. It reaches for the GLOBAL `document` to
// build the wrapper and to `importNode` the lifted elements into it (that is
// the whole point of `importNode`: adopting nodes from the FOREIGN `doc`
// into the page's own document) — so a global `document` has to exist before
// calling it, exactly as it does in a real page. linkedom supplies both: one
// parsed document installed as `globalThis.document` (standing in for the
// live page), and a separate one per test via `DOMParser` (standing in for
// the fetched page).
import { test } from "node:test";
import assert from "node:assert/strict";
import { parseHTML, DOMParser } from "linkedom";
import { extractNote } from "./internal.mjs";

const { document } = parseHTML("<!doctype html><body></body>");
globalThis.document = document;

const parse = (html) => new DOMParser().parseFromString(html, "text/html");

test("extractNote: takes the elements between the heading and the footer, not the footer itself", () => {
  const doc = parse(`<!doctype html><body>
    <div class="idea-head"><h1 class="idea">Title</h1></div>
    <p>Body one</p>
    <div>Body two</div>
    <footer class="idea-footer">Context / Backlinks</footer>
  </body>`);
  const box = extractNote(doc, "https://example.org/ideas/etal.html");
  assert.notEqual(box, null);
  assert.equal(box.className, "idea-window idea-window-plain");
  const inner = box.querySelector(".idea-window-body");
  assert.notEqual(inner, null);
  assert.equal(inner.children.length, 2);
  assert.equal(inner.children[0].tagName, "P");
  assert.equal(inner.children[0].textContent, "Body one");
  assert.equal(inner.children[1].textContent, "Body two");
  assert.equal(box.querySelector("footer"), null);
});

test("extractNote: null when there is no h1.idea at all (not a minted page)", () => {
  const doc = parse(`<!doctype html><body>
    <p>Just a page</p>
    <footer class="idea-footer">f</footer>
  </body>`);
  assert.equal(extractNote(doc, "https://example.org/x.html"), null);
});

test("extractNote: titleless minted page — head wrapper carries the id, no <h1> at all", () => {
  const doc = parse(`<!doctype html><body>
    <div class="idea-head" data-rookery="head" id="maths:26-09-30">
      <span class="idea-tab">tab</span>
    </div>
    <p>Body</p>
    <footer class="idea-footer">f</footer>
  </body>`);
  const box = extractNote(doc, "https://example.org/maths/26-09-30.html");
  assert.notEqual(box, null);
  assert.equal(box.querySelector(".idea-window-body").textContent.trim(), "Body");
  assert.equal(box.hasAttribute("style"), false);
});

test("extractNote: null when the range between heading and footer is empty", () => {
  const doc = parse(`<!doctype html><body>
    <div class="idea-head"><h1 class="idea">Title</h1></div>
    <footer class="idea-footer">f</footer>
  </body>`);
  assert.equal(extractNote(doc, "https://example.org/x.html"), null);
});

test("extractNote: style — the wrapping .idea-head's style wins when both it and the h1 carry one", () => {
  const doc = parse(`<!doctype html><body>
    <div class="idea-head" style="--idea-link-color: red;">
      <h1 class="idea" style="--idea-link-color: blue;">Title</h1>
    </div>
    <p>Body</p>
    <footer class="idea-footer">f</footer>
  </body>`);
  const box = extractNote(doc, "https://example.org/x.html");
  assert.equal(box.getAttribute("style"), "--idea-link-color: red;");
});

test("extractNote: style — falls back to the h1's own style when .idea-head has none", () => {
  const doc = parse(`<!doctype html><body>
    <div class="idea-head">
      <h1 class="idea" style="--idea-link-color: blue;">Title</h1>
    </div>
    <p>Body</p>
    <footer class="idea-footer">f</footer>
  </body>`);
  const box = extractNote(doc, "https://example.org/x.html");
  assert.equal(box.getAttribute("style"), "--idea-link-color: blue;");
});

test("extractNote: rookery 0.2.0 shape — no .idea-head wrapper, h1 is a top-level sibling", () => {
  const doc = parse(`<!doctype html><body>
    <h1 class="idea" style="--idea-link-color: green;">Title</h1>
    <p>Body</p>
    <footer class="idea-footer">f</footer>
  </body>`);
  const box = extractNote(doc, "https://example.org/x.html");
  assert.notEqual(box, null);
  assert.equal(box.getAttribute("style"), "--idea-link-color: green;");
  assert.equal(box.querySelector(".idea-window-body").textContent.trim(), "Body");
});

test("extractNote: renamed css-prefix — h1 carries only the project's stem class plus data-rookery, no idea-* class anywhere", () => {
  const doc = parse(`<!doctype html><body>
    <div class="maths-head" data-rookery="head">
      <h1 class="maths" data-rookery="idea">Title</h1>
    </div>
    <p>Body</p>
    <footer class="maths-footer" data-rookery="footer">f</footer>
  </body>`);
  const box = extractNote(doc, "https://example.org/x.html");
  assert.notEqual(box, null);
  assert.equal(box.querySelector(".idea-window-body").textContent.trim(), "Body");
});

test("extractNote: no style attribute at all when neither the head nor the h1 carries one", () => {
  const doc = parse(`<!doctype html><body>
    <div class="idea-head"><h1 class="idea">Title</h1></div>
    <p>Body</p>
    <footer class="idea-footer">f</footer>
  </body>`);
  const box = extractNote(doc, "https://example.org/x.html");
  assert.equal(box.hasAttribute("style"), false);
});

test("extractNote: drops <script> elements from the lifted range", () => {
  const doc = parse(`<!doctype html><body>
    <div class="idea-head"><h1 class="idea">Title</h1></div>
    <p>Body</p>
    <script>window.evil = true;</script>
    <footer class="idea-footer">f</footer>
  </body>`);
  const box = extractNote(doc, "https://example.org/x.html");
  assert.equal(box.querySelectorAll("script").length, 0);
});

test("extractNote: resolves relative href/src against the fetched page's URL", () => {
  const doc = parse(`<!doctype html><body>
    <div class="idea-head"><h1 class="idea">Title</h1></div>
    <p><a href="../style.css">css</a> <img src="img/a.png"></p>
    <footer class="idea-footer">f</footer>
  </body>`);
  const box = extractNote(doc, "https://example.org/site/ideas/etal.html");
  const a = box.querySelector("a");
  const img = box.querySelector("img");
  assert.equal(a.getAttribute("href"), "https://example.org/site/style.css");
  assert.equal(img.getAttribute("src"), "https://example.org/site/ideas/img/a.png");
});

test("extractNote: leaves a fragment-only link exactly as written", () => {
  const doc = parse(`<!doctype html><body>
    <div class="idea-head"><h1 class="idea">Title</h1></div>
    <p><a href="#loc-3">footnote</a></p>
    <footer class="idea-footer">f</footer>
  </body>`);
  const box = extractNote(doc, "https://example.org/site/ideas/etal.html");
  assert.equal(box.querySelector("a").getAttribute("href"), "#loc-3");
});

test("extractNote: leaves an empty href untouched (does not throw resolving against it)", () => {
  const doc = parse(`<!doctype html><body>
    <div class="idea-head"><h1 class="idea">Title</h1></div>
    <p><a href="">empty</a></p>
    <footer class="idea-footer">f</footer>
  </body>`);
  const box = extractNote(doc, "https://example.org/site/ideas/etal.html");
  assert.equal(box.querySelector("a").getAttribute("href"), "");
});

test("extractNote: window wrapper preserves margin notes, footnotes, and references unchanged", () => {
  const body = `<p>One<sup class="idea-fn-ref" id="fnref-1-1" data-rookery="fn-ref"><a href="#fn-1-1">1</a></sup><span class="idea-sidenote" id="fn-1-1" data-rookery="sidenote"><span class="idea-sidenote-number" data-rookery="sidenote-number">1</span> First note.</span></p><div class="idea-footnotes" data-rookery="footnotes"><h4 class="idea-footnotes-title" data-rookery="footnotes-title">Footnotes</h4><ol class="idea-footnote-list" data-rookery="footnote-list"><li class="idea-footnote" id="fn-1-1" data-rookery="footnote"><a class="idea-fn-backlink" href="#fnref-1-1" data-rookery="fn-backlink">^</a> First note.</li></ol></div><div class="idea-references" data-rookery="references">References here</div>`;
  const doc = parse(`<!doctype html><body>
    <div class="idea-head"><h1 class="idea">Title</h1></div>
    ${body}
    <footer class="idea-footer">f</footer>
  </body>`);
  const box = extractNote(doc, "https://example.org/x.html");
  const inner = box.querySelector(".idea-window-body");
  assert.equal(inner.outerHTML.includes('data-rookery="window-body"'), true);
  assert.equal(inner.innerHTML, body);
  assert.notEqual(inner.querySelector('[data-rookery="sidenote"]'), null);
  assert.notEqual(inner.querySelector('[data-rookery="footnotes"]'), null);
  assert.notEqual(inner.querySelector('[data-rookery="references"]'), null);
});

// A chapter page from a `standalone-pages: false` build: several ideas on one
// page, each found by its heading's raw-label `id` (colon included).
const chapter = `<!doctype html><body>
    <h1>Chapter</h1>
    <div id="idea:a"></div><h2 class="idea" data-rookery="idea">A</h2>
    <p>Body of a</p>
    <div id="idea:b"></div><h2 class="idea" data-rookery="idea">B</h2>
    <p>Body of b</p>
    <h1>Next chapter</h1>
    <p>Not b</p>
  </body>`;

test("extractNote: an id extracts only that idea from a page holding several", () => {
  const box = extractNote(parse(chapter), "https://example.org/book.html", "idea:b");
  assert.notEqual(box, null);
  const inner = box.querySelector(".idea-window-body");
  assert.equal(inner.children.length, 1);
  assert.equal(inner.textContent.trim(), "Body of b");
});

test("extractNote: an id stops at the next heading of the same level", () => {
  const box = extractNote(parse(chapter), "https://example.org/book.html", "idea:a");
  assert.equal(box.querySelector(".idea-window-body").textContent.trim(), "Body of a");
});

test("extractNote: no id gives the whole-page result unchanged", () => {
  // No `h1.idea` on the chapter page, so today's behaviour is `null`.
  assert.equal(extractNote(parse(chapter), "https://example.org/book.html"), null);
  assert.equal(extractNote(parse(chapter), "https://example.org/book.html", null), null);
});

test("extractNote: an id not in the document falls back to the whole-page result", () => {
  const doc = parse(`<!doctype html><body>
    <div class="idea-head"><h1 class="idea">Title</h1></div>
    <p>Body</p>
    <footer class="idea-footer">f</footer>
  </body>`);
  const box = extractNote(doc, "https://example.org/x.html", "idea:missing");
  assert.equal(box.querySelector(".idea-window-body").textContent.trim(), "Body");
});

test("extractNote: an id inside a card extracts the card's content after its head, with the card's style", () => {
  const doc = parse(`<!doctype html><body>
    <div id="idea:a"></div>
    <div class="idea-box" data-rookery="box" style="--idea-link-color: red;">
      <div class="idea-head" data-rookery="head"><span class="idea-tab">tab</span><h2 class="idea" data-rookery="idea">A</h2></div>
      <p>Body of a</p>
      <h3>Inside a</h3>
    </div>
    <div id="idea:b"></div>
    <div class="idea-box" data-rookery="box">
      <div class="idea-head" data-rookery="head"><h2 class="idea" data-rookery="idea">B</h2></div>
      <p>Body of b</p>
    </div>
  </body>`);
  const box = extractNote(doc, "https://example.org/book.html", "idea:a");
  assert.equal(box.getAttribute("style"), "--idea-link-color: red;");
  const inner = box.querySelector(".idea-window-body");
  assert.equal(inner.children.length, 2);
  assert.equal(inner.children[0].textContent, "Body of a");
  assert.equal(inner.children[1].textContent, "Inside a");
});

test("extractNote: an id on the heading itself (older markup) still locates inside a card", () => {
  const doc = parse(`<!doctype html><body>
    <div class="idea-box" data-rookery="box" style="--idea-link-color: red;">
      <div class="idea-head" data-rookery="head"><h2 class="idea" data-rookery="idea" id="idea:a">A</h2></div>
      <p>Body of a</p>
    </div>
  </body>`);
  const box = extractNote(doc, "https://example.org/book.html", "idea:a");
  assert.equal(box.getAttribute("style"), "--idea-link-color: red;");
  assert.equal(box.querySelector(".idea-window-body").textContent.trim(), "Body of a");
});

test("extractNote: an anchor before a card extracts the second note, not the first", () => {
  const doc = parse(`<!doctype html><body>
    <div id="idea:a"></div>
    <div class="idea-box" data-rookery="box"><div class="idea-head" data-rookery="head"><h2 data-rookery="idea">A</h2></div><p>Body of a</p></div>
    <div id="idea:b"></div>
    <div class="idea-box" data-rookery="box" style="--x: 1;"><div class="idea-head" data-rookery="head"><h2 data-rookery="idea">B</h2></div><p>Body of b</p></div>
  </body>`);
  const box = extractNote(doc, "https://example.org/book.html", "idea:b");
  assert.equal(box.getAttribute("style"), "--x: 1;");
  assert.equal(box.querySelector(".idea-window-body").textContent.trim(), "Body of b");
});

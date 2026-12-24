// Real-engine regression for the rehydrate re-run of `#search-modal`. rheo's
// dev server morphs a content edit into the live page, which can move the
// preview pane's node into the list pane's slot, then re-runs every `init()`.
// A first pass that was not aborted keeps its closure over the moved node and
// renders the selected note into the list pane. The morph is imitated by hand
// here; the built demo has no dev server.
import assert from "node:assert/strict";
import { serve, requireBuild, run } from "../../../../../test/browser/harness.mjs";

const ROOT = new URL("../../demo/rheo/build/html/", import.meta.url).pathname;
requireBuild(`${ROOT}index.html`, "cd search/0.2.2/demo/rheo && just check");

const DIALOG = "dialog[data-rookery-search]";

const wordFrom = (title) =>
  title.trim().split(/\s+/).find((w) => /^[A-Za-z]{3,}$/.test(w)) ?? title.trim();

const { origin, close } = await serve(ROOT);
try {
  await run("search-rehydrate", async ({ newPage }) => {
    const page = await newPage();
    await page.goto(`${origin}/index.html`);

    await page.evaluate(() => {
      const panes = document.querySelector(".rookery-search-panes");
      const prev = panes.querySelector(".rookery-search-preview");
      prev.className = "rookery-search-list";
      prev.setAttribute("role", "listbox");
      prev.replaceChildren();
      const fresh = document.createElement("div");
      fresh.className = "rookery-search-preview";
      panes.replaceChildren(prev, fresh);
      for (const r of globalThis.__rheoRehydrate ?? []) r();
    });
    await page.waitForTimeout(500);

    await page.click(".rookery-search-trigger");
    const dialog = page.locator(DIALOG);
    const firstTitle = await dialog.locator(".rookery-search-list .rookery-search-title").first().textContent();
    await dialog.locator(".rookery-search-input").fill(wordFrom(firstTitle));
    await dialog.locator('.rookery-search-preview [data-rookery="window"]').first().waitFor({ timeout: 10_000 });

    assert.equal(
      await dialog.locator('.rookery-search-list [data-rookery="window"]').count(),
      0,
      "a stale first-pass wiring rendered the preview into the list pane",
    );
    assert.equal(page.errors.length, 0, `page recorded errors: ${page.errors}`);
  });
} finally {
  await close();
}

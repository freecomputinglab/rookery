// The Pagefind body provider: full-text hits from a site's Pagefind index,
// merged in after the built-in name and term results.
//
// Core marks each minted note page with `data-pagefind-meta="id:<note id>"`,
// so every Pagefind result resolves to a `meta.id` naming its note; nothing
// here reads a URL or an excerpt. A site with no index is the normal case:
// the import fails, no provider is installed, and search is unchanged.

import { setBodyProvider } from "./body.js";

export const pagefindProvider = (load, limit = 50) => {
  let loaded = null;
  const search = async (text) => {
    loaded ??= load();
    const pf = await loaded;
    const res = await pf.search(text);
    const datas = await Promise.all(res.results.slice(0, limit).map((r) => r.data()));
    const hits = [];
    datas.forEach((d, i) => {
      const id = d?.meta?.id;
      if (typeof id === "string") hits.push({ id, score: limit - i });
    });
    return hits;
  };
  return { search };
};

// Installs the provider when the page's index element carries a depth prefix
// (asset mode) and `<site root>/pagefind/pagefind.js` imports. Inline mode
// serves `file://`, where a module import cannot work, and has no prefix.
export const initPagefind = async (doc = document) => {
  const el = doc.querySelector("[data-rookery-search-base]");
  if (!el) return false;
  try {
    const url = new URL(`${el.dataset.rookerySearchBase}pagefind/pagefind.js`, doc.baseURI).href;
    const mod = await import(/* @vite-ignore */ url);
    setBodyProvider(pagefindProvider(() => Promise.resolve(mod)));
    return true;
  } catch {
    return false;
  }
};

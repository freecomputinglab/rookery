# site/ — rookery.ohrg.org

The documentation site for [`@rookery/core`](https://tangled.org/fcl.ohrg.org/rookery),
built with [Rheo](https://rheo.ohrg.org) — and written with rookery. It deploys to
rookery.ohrg.org from this directory (Cloudflare Pages, `wrangler.toml`).

## Getting started 

With [Rheo installed](https://rheo.ohrg.org/getting-started), run:

```sh
just watch   # live-rebuild and open
just build   # one-shot HTML into build/html/
```

The site builds against the packages in this checkout (`path = "../packages"` in `rheo.toml`).



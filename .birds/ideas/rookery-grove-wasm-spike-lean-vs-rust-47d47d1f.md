---
id: rookery-grove-wasm-spike-lean-vs-rust-47d47d1f
short-id: 47d
title: 'Grove wasm spike: Lean vs Rust'
created-at: 2026-12-28T10:50:45+01:00
priority: 4
labels:
- feat-groves
deps: []
closed: false
---
Measure whether a Lean function can be compiled to a WebAssembly module that loads both as a Typst plugin and in a browser, and compare it with the same function in Rust. The result feeds the grove implementation design bird, which is choosing between Lean, Rust (verified with Aeneas or Verus) and Typst/JS twins. This is a throwaway spike: the code lives under `docs/docs/spikes/grove-wasm/`, the report is `docs/spikes/grove-wasm.md` (beside the other spike reports there), and nothing in `packages/` changes.

Touches: docs/docs/spikes/grove-wasm/, docs/spikes/grove-wasm.md, flake.nix

## Background

- A Typst plugin is a wasm module loaded with `plugin("x.wasm")`. Its exported functions take byte buffers and return one, through Typst's "wasm minimal protocol": the module may import only `typst_env.wasm_minimal_protocol_write_args_to_buffer` and `typst_env.wasm_minimal_protocol_send_result_to_host`. Any other import (WASI from Emscripten or `wasm32-wasi`) fails to load unless stubbed; the `wasi-stub` tool from the Typst plugin ecosystem (repository `astrale-sharp/wasm-minimal-protocol`) replaces them with no-ops. Read the Typst `plugin` docs (`typst docs` is not available offline; use https://typst.app/docs/reference/foundations/plugin/) before writing the glue.
- Lean compiles to C (`lake build` with the C files under `.lake/build/ir`), and Lean's own runtime is C/C++. Emscripten (`emscripten` in nixpkgs) can compile both to wasm. The runtime's threading must be disabled or stubbed.
- Machine conventions: `elan` is global; a project pins its Lean version with `lean-toolchain` plus the `lean4-nix` flake input. Read `/etc/nixos/docs/lean.md` first. Add `emscripten`, `rustup` or a Rust toolchain with the `wasm32-unknown-unknown` target, and `wasi-stub` (build from source if not packaged) to the root `flake.nix` devShell, never globally.

## Steps

1. The function under test, in both languages: `eval(query, tags) -> bool`, where `query` is a tiny JSON tree (`{"tag": "a"}`, `{"not": q}`, `{"and": [..]}`, `{"or": [..]}`) and `tags` a JSON array of strings, both passed as bytes. JSON parsing may be hand-rolled; it only needs this shape.
2. `docs/spikes/grove-wasm/lean/`: a Lake project implementing it, compiled to C, then to wasm with Emscripten against Lean's runtime, single-threaded, with WASI imports stubbed. Record every obstacle and workaround in the report, including any that stop the attempt.
3. `docs/spikes/grove-wasm/rust/`: the same function using the `wasm-minimal-protocol` crate, built for `wasm32-unknown-unknown`.
4. `docs/spikes/grove-wasm/test.typ`: loads each module with `plugin(..)` and asserts results on five or so queries; a loop calling it 1000 times to estimate per-call cost (`typst compile` timing with and without the loop).
5. `docs/spikes/grove-wasm/browser.html` (plus a few lines of JS): loads each module with `WebAssembly.instantiate`, supplying the two `typst_env` functions itself, and logs the same results. Run it with any static server and a headless browser if one is in the devShell; otherwise record that it was not run.
6. `docs/spikes/grove-wasm.md`: for each language, whether it loaded in Typst and in the browser, module size (raw and gzipped), per-call cost, the toolchain steps, and the obstacles from step 2.

## Not to do

- Don't touch `packages/`, `site/` or `examples/`.
- Don't implement grove beyond the four node kinds above.
- If the Lean build cannot be made import-free after a reasonable attempt, stop and record why; the negative result is the deliverable.

## VERIFY

- `typst compile docs/spikes/grove-wasm/test.typ` passes for the Rust module, and for the Lean module if step 2 succeeded.
- `docs/spikes/grove-wasm.md` exists and reports size, per-call cost and outcome for both languages.
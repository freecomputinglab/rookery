---
id: rookery-grove-parameters-environment-and-9849f389
short-id: '984'
title: Grove parameters, environment and relational context
created-at: 2026-12-28T11:09:24+01:00
priority: 4
labels:
- feat-groves
- human
deps: []
closed: false
---
A grove query can only talk about one idea's own tags, and its parameters are spliced into the text. Both stop being enough once groves back roles for agents in birds (a role names one grove; a flight acts under a role). Three gaps:

- **Parameters are spliced as text.** The settled authoring form substitutes `repr(value)` into the query text (`` grove(`a.date > cutoff`, cutoff: ..) ``). That is the SQL-injection pattern: a string or label whose `repr` contains grove syntax becomes query structure. Typst also doesn't specify `repr` as a stable format, so the canonical literal text moves with the Typst version, as does any claim that "every grove query is valid Typst 0.15.1".
- **There is no environment.** CEL's value in policy work is largely `request.auth` and `request.time`. Grove has neither, so a policy can't say "now" (`datetime.today()` is frozen at build time) or "the principal acting", and every flight that needs its own context needs its own static, named grove.
- **An agent's context is relational.** The natural context for a bird is the bird, its `blocked-by` closure, its label siblings and what it links to. That is reachability, which grove deliberately excludes (membership is a unary test on one idea's tags). Without a decision, each consumer will hand-roll the closure.

## Solution

A recorded decision on:

1. **Parameter binding.** Parameters bind as nodes in the JSON tree (`{"param": "cutoff"}`, with values supplied beside the query as JSON values), never by text substitution; the text form gets a parameter syntax that is not Typst evaluation. The canonical literal text is defined by grove's spec, with Typst's current `repr` matching it rather than defining it.
2. **Environment.** Whether grove has a read-only environment (e.g. `env.now`, `env.principal`, `env.bird`) supplied by the evaluator's caller, which names are reserved for it, and that a build supplies a fixed one so builds stay reproducible.
3. **Parameterized groves.** Whether a defined grove may take parameters (a grove family, e.g. `flight-context(bird)`), how a role names one (birds' roles map one to one with groves), and whether an instantiated family member is a grove for namespace purposes.
4. **Relational context.** One of: labels become tags, so a label grove (`feat-groves`) covers most bird contexts; a bounded primitive such as `reachable(from: <idea:x>, via: "blocked-by", depth: n)`; or closures precomputed into derived tags whenever deps change, keeping the language unary.

## Method

**Where.** The grove query language bird (`394`) records "Authoring in Typst" as settled with `repr` substitution; this bird reopens that one point. Its open decision 2 (the JSON tree) needs the `param` and environment nodes reserved.

**Context.** The decidability constraint recorded in the query-language bird's open decision 1 applies here: a reachability primitive is the one addition most likely to make "can this role's grove ever contain X?" expensive to answer, and a parameterized grove's containment has to hold for every argument. Precomputed derived tags keep the language unary and push the graph work to write time, which birds already does when it checks dependency cycles under its graph lock.

**Open decisions:** the four above. For 4, decide too whether birds' `labels` and rookery's tags become the same thing for grove purposes.

**Not in scope:** how roles are granted and checked in birds.

**Done when:** each answer is recorded here and the grove query language bird is edited to match (its "Authoring in Typst" bullet and open decision 2 at least).
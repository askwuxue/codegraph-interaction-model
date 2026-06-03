---
name: codegraph-interaction-model
description: Use when Codex needs to analyze a frontend reference route/page with CodeGraph and source reads, then produce a reusable interaction model and implementation contract for later coding. Trigger for requests like extracting page interactions, learning a reference page's data flow, turning a route into a transferable interaction spec, or avoiding reference-page-specific output.
---

# Codegraph Interaction Model

## Overview

Use a reference route as evidence, not as the target design. Produce a concise Interaction Implementation Spec that later coding agents can follow without rereading the reference page or copying reference-page business names, API names, labels, or field names.

An Evidence Bundle is never the final deliverable. It is only raw material for resolving the implementation chain and writing the final model.

## Core Principle

Separate output into three layers:

```text
Evidence
  Source-backed facts from the reference route/page. Keep this as intermediate material.

Resolved Model
  Normalized behavior extracted from those facts.

Implementation Contract
  Target-agnostic adapters, state transitions, acceptance criteria, and coding guidance.
```

Reference-specific details belong only in `Reference Appendix`. The main model must remain useful when the reference route changes.

## Workflow

1. Confirm CodeGraph is available and fresh:

```bash
codegraph status
```

If the index is missing or stale, run the least invasive relevant command:

```bash
codegraph init -i
# or
codegraph index
# or
codegraph sync
```

2. Collect concise graph evidence. Prefer the bundled script when the user provides a route:

```bash
.codex/skills/codegraph-interaction-model/scripts/collect-codegraph-context.sh "<route>"
```

Add targeted symbols/APIs when known. This keeps evidence short and makes candidate裁决 easier:

```bash
.codex/skills/codegraph-interaction-model/scripts/collect-codegraph-context.sh \
  --route "<route>" \
  --symbols "RouteConstant,PageComponent,StateHook" \
  --apis "primaryApi,secondaryApi"
```

Use `--include-context` only for manual review. Do not put long raw context into the final spec by default.

3. Split broad CodeGraph queries when recall is noisy:

```bash
codegraph query "<route>"
codegraph query "<route constant>"
codegraph context "<route constant>"
codegraph query "<page component>"
codegraph query "<shared container or hook>"
codegraph callees "<controller component or hook>"
codegraph callers "<api function>"
codegraph impact "<symbol>" # only when change risk matters
```

4. Read only the source needed to verify the graph result:

- route map and route config
- page component
- shared template/container
- state hooks/controllers
- API declarations
- interaction components such as filters, search, tables, tabs, export, dialogs
- config/column files only when needed to understand behavior

5. Produce the final artifact. Default path:

```text
docs/interaction-models/<normalized-model-name>.md
```

This file is the primary output for later coding agents. It should be concise and implementation-ready. If the user also gives a concrete target page/feature, add:

```text
docs/implementation-contracts/<target-slug>.md
```

Read `references/output-contract.md` before writing either artifact.

For a complete fill-in skeleton, read `references/artifact-template.md`.

## Evidence Resolution

Before writing the final interaction model, resolve the evidence into a confidence-scored implementation chain. Use a table like:

| Question | Resolved Answer | Confidence | Evidence |
|---|---|---|---|
| Which route constant? | Accepted symbol or unresolved | high/medium/low | File path + line |
| Which route config? | Accepted route record or unresolved | high/medium/low | File path + line |
| Which page component? | Accepted component or unresolved | high/medium/low | File path + line |
| Which state owner? | Accepted hook/controller or unresolved | high/medium/low | File path + line |
| Which primary API? | Normalized role plus reference API | high/medium/low | File path + line |
| Which secondary API? | Normalized role plus reference API | high/medium/low | File path + line |

Confidence guidance:

- `high`: CodeGraph and source reads agree, and the chain is directly referenced.
- `medium`: The symbol is likely in-chain, but one link is inferred from naming, config, or shared component usage.
- `low`: Candidate evidence exists, but there are multiple plausible symbols or missing source confirmation.

Handle noisy results explicitly:

- Accepted candidates go in Evidence Resolution.
- Rejected candidates may be summarized when they are likely to mislead.
- Unresolved candidates go in Open Questions, not hidden assumptions.

## Normalization Rules

Convert reference names into generic concepts in the main body:

| Reference Detail | Main Model Concept |
|---|---|
| `condition`, `params`, `formData` | `query` |
| `activeRow`, `currentRecord` | `selectedRow` |
| `getXxxStat`, `fetchXxxList` | `fetchPrimaryData` |
| detail/list API derived from row | `fetchSecondaryData` |
| `underwriterCode`, `issuerId`, `regionCode` | `selectedRow-derived parameter` |
| product label text | capability label or role |
| route/component/API names | Reference Appendix only |

## Output Rules

- Never stop at a raw Evidence Bundle.
- Never hand a noisy raw Evidence Bundle to a later coding agent as the implementation basis.
- Ground every extracted behavior in source evidence.
- Do not include Figma or design-node analysis.
- Do not invent behavior that is not visible in code.
- Do not make the main contract depend on the reference route's business vocabulary.
- Keep reference route names, API names, field names, labels, and file paths in `Reference Appendix`.
- Include source links with absolute file paths and line numbers when reporting to the user.
- Prefer reusable adapters and state transitions over page-specific recipes.
- Include open questions when the reference page does not reveal enough evidence.
- The main artifact should be short enough to read quickly; keep full raw CodeGraph output in `.tmp/` or discard it.

## Completion Check

Before finalizing, verify the artifact answers:

- What is the resolved route-to-component-to-state-to-API chain?
- What reusable interaction pattern did the reference page demonstrate?
- Which capabilities are required, optional, or conditional?
- What normalized state shape should a target implementation use?
- Which adapters must the target page provide?
- What are the state transitions for filter/search/sort/pagination/row selection/tab/export?
- Which reference facts support the model, and where are they quarantined?

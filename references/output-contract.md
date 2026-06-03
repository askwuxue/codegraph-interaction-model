# Output Contract

Use this structure for final Interaction Implementation Specs produced by `codegraph-interaction-model`. Raw Evidence Bundles are intermediate and must not be treated as final artifacts.

## File Naming

Use a model name, not the reference page name:

```text
docs/interaction-models/<model-name>.md
```

Good:

```text
docs/interaction-models/master-detail-table.md
docs/interaction-models/filterable-data-table.md
docs/interaction-models/tabbed-dependent-list.md
```

Avoid:

```text
docs/interaction-models/bond-bondRelated-UWRanking.md
```

If there is a concrete target page or feature:

```text
docs/implementation-contracts/<target-slug>.md
```

## Required Sections

### 1. Executive Summary

State the reusable pattern and the implementation value in two to four sentences. Mention the reference route only as evidence. Make clear that this document, not the raw Evidence Bundle, is the handoff for later coding.

### 2. Reference Evidence Summary

Summarize the reference route and observed pattern. Keep this section short.

```text
Reference route: <route>
Observed pattern: <pattern>
Evidence confidence: high | medium | low
```

### 3. Evidence Resolution

Resolve raw CodeGraph/source evidence into accepted conclusions.

| Question | Resolved Answer | Confidence | Evidence |
|---|---|---|---|
| Route constant | <accepted symbol or unresolved> | high/medium/low | <source path:line> |
| Route config | <accepted route config or unresolved> | high/medium/low | <source path:line> |
| Page component | <accepted page component or unresolved> | high/medium/low | <source path:line> |
| State owner | <accepted hook/controller or unresolved> | high/medium/low | <source path:line> |
| Primary data role | `fetchPrimaryData` backed by <reference API> | high/medium/low | <source path:line> |
| Secondary data role | `fetchSecondaryData` backed by <reference API> | high/medium/low | <source path:line> |

If CodeGraph returns noisy candidates, include a short note:

```text
Rejected candidates: <symbol/file> because <reason>.
Unresolved candidates: <question>.
```

Do not paste long raw context blocks here. Link to or mention the evidence bundle only when traceability is needed.

### 4. Reusable Interaction Pattern

Name the pattern by behavior, not by business domain.

```text
Pattern name: <e.g. master-detail-filterable-table>
Applies when: <conditions where this model is useful>
Does not apply when: <boundaries>
```

### 5. Interaction Capabilities

Use required/optional/conditional labels.

| Capability | Level | Normalized Description |
|---|---|---|
| Primary filter | required | Updates `query` and reloads primary data |
| Keyword search | optional | Writes `query.keyword` or equivalent |
| Row selection | conditional | Sets `selectedRow` to drive dependent regions |

### 6. Normalized State Model

Prefer this baseline and extend only when evidence requires it:

```ts
interface InteractionState<Row = unknown> {
  query: Record<string, unknown>;
  selectedRow?: Row;
  pagination: {
    page: number;
    pageSize: number;
    total?: number;
    mode?: 'frontend' | 'backend';
  };
  sorting?: {
    field: string;
    order: 'asc' | 'desc';
  };
  activeTab?: string;
  loading: {
    primary: boolean;
    secondary?: boolean;
  };
  error?: {
    primary?: boolean;
    secondary?: boolean;
  };
}
```

### 7. Data Flow Contract

Describe the reusable flow, not the reference implementation names.

```text
initialLoad
→ buildDefaultQuery
→ fetchPrimaryData
→ renderPrimaryRegion
→ chooseInitialSelection if dependent regions exist
→ buildSecondaryQuery from selectedRow/query/activeTab
→ fetchSecondaryData
→ renderSecondaryRegion
```

Use Mermaid when helpful.

### 8. Interaction Contract

| User Action | State Effect | Data Effect | UI Effect |
|---|---|---|---|
| Change filter | Reset page and update `query` | Fetch primary data | Refresh primary region |
| Click row | Update `selectedRow` | Fetch dependent data if configured | Mark selected row |

### 9. Adapter Contract

Define the minimum target-page surface.

```ts
interface PageInteractionAdapters<Row = unknown, Query = Record<string, unknown>> {
  getDefaultQuery(): Query;

  fetchPrimaryData(query: Query, state: InteractionState<Row>): Promise<{
    rows: Row[];
    total?: number;
  }>;

  getRowKey(row: Row): string;

  buildSecondaryQuery?(
    selectedRow: Row,
    query: Query,
    activeTab?: string,
  ): Record<string, unknown>;

  fetchSecondaryData?(query: Record<string, unknown>): Promise<{
    rows: unknown[];
    total?: number;
  }>;

  exportData?(query: Query, state: InteractionState<Row>): Promise<void> | void;
}
```

### 10. Implementation Checklist

Write concrete target-agnostic steps that a later coding AI can follow:

- Identify target page query fields and map them into `query`.
- Implement or reuse primary data loading around `fetchPrimaryData`.
- Isolate reference-specific fields behind adapters.
- Add secondary loading only when the target has dependent regions.

### 11. Acceptance Criteria

Write target-agnostic criteria:

- Changing any primary filter resets pagination and reloads primary data.
- Loading, empty, and error states are visible independently for primary and secondary regions.
- Reference-specific field names are isolated behind adapters.
- Dependent regions do not request until required row-derived parameters exist.

### 12. Implementation Guidance

Give coding guidance without copying the reference page. Mention likely reusable local components only if the target codebase clearly has them.

### 13. Open Questions

List missing evidence or decisions needed before implementation.

### 14. Reference Appendix

Only here include:

- reference route
- route constants
- component names
- hook names
- API function names
- endpoints
- field names
- labels
- source file paths and line numbers

This appendix supports traceability but is not the target implementation contract.

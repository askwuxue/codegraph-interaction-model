# Artifact Template

Use this template for the final Interaction Implementation Spec. Replace placeholders, remove irrelevant optional rows, and keep reference-specific names in `Reference Appendix`. The final artifact is for later coding agents; it must be much shorter and clearer than raw CodeGraph evidence.

Good model names:

- `master-detail-filterable-table`
- `filterable-data-table`
- `tabbed-dependent-list`
- `search-driven-results-panel`

Avoid model names that copy the reference route:

- `bond-bondRelated-UWRanking`
- `underwriter-ranking-page`
- `LINK_BOND_UW_RANKING-model`

```markdown
# Interaction Implementation Spec: <model-name>

## Executive Summary

Reference route `<reference-route>` demonstrates a `<model-name>` interaction pattern. The reusable behavior is `<one-sentence behavior summary>`.

This spec is intended to guide later implementation by defining normalized state, adapters, state transitions, and acceptance criteria. Reference-specific names are quarantined in the Reference Appendix.

## Reference Evidence Summary

Reference route: `<reference-route>`
Observed pattern: `<pattern>`
Evidence confidence: `high | medium | low`

Short evidence summary:

- `<source-backed fact 1>`
- `<source-backed fact 2>`
- `<source-backed fact 3>`

## Evidence Resolution

| Question | Resolved Answer | Confidence | Evidence |
|---|---|---|---|
| Route constant | `<accepted symbol or unresolved>` | high/medium/low | `<source path:line>` |
| Route config | `<accepted route record or unresolved>` | high/medium/low | `<source path:line>` |
| Page component | `<accepted page component or unresolved>` | high/medium/low | `<source path:line>` |
| State owner | `<accepted hook/controller or unresolved>` | high/medium/low | `<source path:line>` |
| Primary data role | `fetchPrimaryData` backed by `<reference API>` | high/medium/low | `<source path:line>` |
| Secondary data role | `fetchSecondaryData` backed by `<reference API>` | high/medium/low | `<source path:line>` |
| Export role | `exportData` backed by `<reference component/API>` or not applicable | high/medium/low | `<source path:line>` |

Rejected candidates:

- `<candidate>`: rejected because `<reason>`.
- `<noisy raw context>`: omit from main spec because `<reason>`.

Unresolved evidence:

- `<question or missing link>`.

## Reusable Interaction Pattern

Pattern name: `<model-name>`

Applies when:

- The page has a primary query state.
- The page renders primary data from that query.
- The page may have downstream regions driven by selected primary data.
- The target implementation can isolate business field names behind adapters.

Does not apply when:

- The page is purely static.
- The page has no data-loading lifecycle.
- The dependent region requires unrelated global state that cannot be derived from query/selection.

## Interaction Capabilities

| Capability | Level | Normalized Description |
|---|---|---|
| Initial primary load | required | Build default `query`, fetch primary data, render primary region |
| Primary filter | required/optional | Update `query`, reset page, refetch primary data |
| Keyword search | optional | Write keyword-like value into `query`, reset page, refetch primary data |
| Table sorting | optional | Update `sorting`, refetch or locally sort primary data |
| Pagination | required/optional | Update `pagination.page`; mode is `frontend` or `backend` |
| Row selection | conditional | Set `selectedRow` and drive dependent regions |
| Dependent tabs/panels | conditional | Build secondary query from `selectedRow`, `query`, and `activeTab` |
| Export | optional | Export using current normalized `query` and state |
| Empty/error/loading states | required | Render independently for primary and secondary regions |

## Normalized State Model

```ts
interface InteractionState<Row = unknown, Query = Record<string, unknown>> {
  query: Query;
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

State ownership:

- `query`: `<who owns it in the target or recommended owner>`
- `selectedRow`: `<who owns it or not applicable>`
- `pagination`: `<frontend/backend mode decision>`
- `activeTab`: `<tab owner or not applicable>`

## Data Flow Contract

```text
initialLoad
→ buildDefaultQuery
→ fetchPrimaryData(query, state)
→ normalize rows and total
→ renderPrimaryRegion
→ chooseInitialSelection if dependent regions exist
→ buildSecondaryQuery(selectedRow, query, activeTab)
→ fetchSecondaryData(secondaryQuery)
→ renderSecondaryRegion
```

```mermaid
flowchart TD
  A["Default query"] --> B["fetchPrimaryData"]
  B --> C["Primary region"]
  C --> D{"Dependent region?"}
  D -- "yes" --> E["selectedRow"]
  E --> F["buildSecondaryQuery"]
  F --> G["fetchSecondaryData"]
  G --> H["Secondary region"]
  D -- "no" --> I["Done"]
```

## Interaction Contract

| User Action | State Effect | Data Effect | UI Effect |
|---|---|---|---|
| Change filter | Reset page, update `query` | Fetch primary data | Refresh primary region |
| Search keyword | Reset page, update keyword-like query field | Fetch primary data | Refresh results and optional highlight |
| Sort primary table | Update `sorting`, reset page if backend sorted | Fetch or locally sort primary data | Update sort indicator |
| Change page | Update `pagination.page` | Fetch page or slice local rows | Scroll/anchor primary region if applicable |
| Click primary row | Update `selectedRow` | Fetch dependent data if configured | Mark selected row |
| Switch dependent tab | Update `activeTab` | Fetch tab data if configured | Render active panel |
| Export | Read `query` and state | Call export adapter | Download/export current view |
| Clear filters | Restore default `query`, reset page/sort as needed | Fetch primary data | Reset controls and results |

## Adapter Contract

```ts
interface PageInteractionAdapters<Row = unknown, Query = Record<string, unknown>> {
  getDefaultQuery(): Query;

  fetchPrimaryData(query: Query, state: InteractionState<Row, Query>): Promise<{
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

  exportData?(query: Query, state: InteractionState<Row, Query>): Promise<void> | void;
}
```

Adapter mapping notes:

- `fetchPrimaryData`: `<target mapping guidance>`
- `fetchSecondaryData`: `<target mapping guidance or not applicable>`
- `buildSecondaryQuery`: `<which selectedRow fields are needed, described generically>`
- `exportData`: `<current query export semantics or not applicable>`

## Implementation Checklist

- [ ] Define target `Query` type and default values.
- [ ] Map target filter/search controls into `query`.
- [ ] Implement primary loading through `fetchPrimaryData`.
- [ ] Decide frontend vs backend pagination.
- [ ] Add sorting behavior if the target has sortable primary data.
- [ ] Add row selection only if dependent regions exist.
- [ ] Implement `buildSecondaryQuery` without leaking reference-specific field names into shared logic.
- [ ] Add independent loading/empty/error states for primary and secondary regions.
- [ ] Add export only if the target has a matching export requirement.

## Acceptance Criteria

- Changing any primary filter resets pagination and reloads primary data.
- Search and filter changes update the same normalized `query` state.
- Sorting updates normalized `sorting` and is reflected in request or local ordering.
- Dependent regions do not request until required row-derived values exist.
- Reference-specific field names are isolated behind adapters.
- Loading, empty, and error states are visible and independently testable.
- The main model remains understandable without reading the Reference Appendix.
- A later coding agent can implement the same interaction pattern from this spec without opening the raw Evidence Bundle.

## Open Questions

- `<missing evidence or product decision>`
- `<ambiguous interaction>`

## Reference Appendix

Reference-specific details only below this line.

### Route and Components

- Route: `<reference-route>`
- Route constant: `<reference symbol>`
- Route config: `<source path:line>`
- Page component: `<source path:line>`
- Shared container/hook: `<source path:line>`

### APIs and Fields

- Primary API: `<reference API name and endpoint>`
- Secondary API: `<reference API name and endpoint>`
- Export: `<reference export component/API>`
- Reference fields: `<field names observed in source>`

### Source Links

- `<absolute source path:line>`: `<why this source matters>`
```

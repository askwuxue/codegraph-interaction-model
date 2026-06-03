#!/usr/bin/env bash
set -euo pipefail

ROUTE=""
EXTRA_TERMS=""
SYMBOLS=""
APIS=""
INCLUDE_CONTEXT=0
QUERY_LIMIT="${CODEGRAPH_QUERY_LIMIT:-8}"

if [[ "${1:-}" != --* ]]; then
  # Backwards-compatible usage:
  #   collect-codegraph-context.sh "<route>" "[extra terms]"
  ROUTE="${1:-}"
  EXTRA_TERMS="${2:-}"
else
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --route)
        ROUTE="${2:-}"
        shift 2
        ;;
      --symbols)
        SYMBOLS="${2:-}"
        shift 2
        ;;
      --apis)
        APIS="${2:-}"
        shift 2
        ;;
      --extra-query)
        EXTRA_TERMS="${2:-}"
        shift 2
        ;;
      --include-context)
        INCLUDE_CONTEXT=1
        shift
        ;;
      --limit)
        QUERY_LIMIT="${2:-}"
        shift 2
        ;;
      --help|-h)
        cat <<'EOF'
Usage:
  collect-codegraph-context.sh "<route>" "[extra terms]"
  collect-codegraph-context.sh --route "<route>" [--symbols "A,B,C"] [--apis "apiA,apiB"] [--extra-query "terms"] [--include-context] [--limit 8]

Writes a Markdown evidence bundle to:
  ${CODEGRAPH_CONTEXT_DIR:-.tmp/codegraph-interaction-model}/<route-slug>.md

Default output is concise candidate evidence. Use --include-context only when you need raw CodeGraph context blocks for manual review.
EOF
        exit 0
        ;;
      *)
        echo "Unknown argument: $1" >&2
        exit 2
        ;;
    esac
  done
fi

if [[ -z "$ROUTE" ]]; then
  echo "Usage: $0 <route> [extra terms] OR $0 --route <route> [--symbols A,B] [--apis apiA,apiB]" >&2
  exit 2
fi

if ! command -v codegraph >/dev/null 2>&1; then
  echo "codegraph command not found on PATH" >&2
  exit 127
fi

cg() {
  NO_COLOR=1 TERM=dumb codegraph "$@"
}

strip_ansi() {
  perl -pe 's/\e\[[0-9;]*[A-Za-z]//g'
}

split_csv() {
  local raw="$1"
  if [[ -z "$raw" ]]; then
    return 0
  fi
  printf '%s' "$raw" | tr ',' '\n' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' | sed '/^$/d'
}

run_block() {
  local title="$1"
  shift
  echo "## $title"
  echo
  echo '```text'
  { cg "$@" </dev/null 2>&1 || true; } | strip_ansi
  echo '```'
  echo
}

run_query_block() {
  local title="$1"
  local search="$2"
  run_block "$title" query --limit "$QUERY_LIMIT" "$search"
}

slug="$(
  printf '%s' "$ROUTE" \
    | sed 's#^/##; s#[/:?&= ]#-#g; s#[^A-Za-z0-9._-]#-#g; s#--*#-#g; s#-$##'
)"

out_dir="${CODEGRAPH_CONTEXT_DIR:-.tmp/codegraph-interaction-model}"
mkdir -p "$out_dir"
out_file="$out_dir/${slug:-route}.md"

{
  echo "# CodeGraph Evidence Bundle"
  echo
  echo "Route: \`$ROUTE\`"
  echo "Generated: $(date -u '+%Y-%m-%dT%H:%M:%SZ')"
  echo "Mode: concise candidate evidence"
  echo
  run_block "CodeGraph Status" status
  run_query_block "Route Query" "$ROUTE"
  if [[ -n "$EXTRA_TERMS" ]]; then
    echo "Terms: \`$EXTRA_TERMS\`"
    echo
    run_query_block "Extra Query" "$EXTRA_TERMS"
  fi
  if [[ -n "$SYMBOLS" ]]; then
    echo "## Symbol Evidence"
    echo
    while IFS= read -r symbol || [[ -n "$symbol" ]]; do
      [[ -z "$symbol" ]] && continue
      echo "### Symbol: \`$symbol\`"
      echo
      run_query_block "Query: $symbol" "$symbol"
      if [[ "$INCLUDE_CONTEXT" -eq 1 ]]; then
        run_block "Context: $symbol" context --max-nodes 12 --max-code 0 "$symbol"
      fi
      run_block "Callees: $symbol" callees "$symbol"
    done < <(split_csv "$SYMBOLS")
  fi
  if [[ -n "$APIS" ]]; then
    echo "## API Evidence"
    echo
    while IFS= read -r api || [[ -n "$api" ]]; do
      [[ -z "$api" ]] && continue
      echo "### API: \`$api\`"
      echo
      run_query_block "Query: $api" "$api"
      if [[ "$INCLUDE_CONTEXT" -eq 1 ]]; then
        run_block "Context: $api" context --max-nodes 12 --max-code 0 "$api"
      fi
      run_block "Callers: $api" callers "$api"
    done < <(split_csv "$APIS")
  fi
  echo "## Resolution Checklist"
  echo
  cat <<'EOF'
Use this evidence to fill the final artifact's Evidence Resolution table:

- Which route constant is accepted?
- Which route config loads the page component?
- Which page component is accepted?
- Which shared container or hook owns interaction state?
- Which API is the primary data role?
- Which API is the secondary/dependent data role?
- Which CodeGraph candidates are rejected as noise?
- Which links still require source reads?

This bundle is not the final deliverable. Do not paste it to later coding agents as the implementation basis.
Write a concise Interaction Implementation Spec after resolving accepted/rejected/noisy candidates.
EOF
} > "$out_file"

echo "$out_file"

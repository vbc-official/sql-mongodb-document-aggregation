#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="064"
SKILL_SLUG="sql-mongodb-document-aggregation"
REPO_URL="https://github.com/vbc-official/sql-mongodb-document-aggregation.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Document Shapes & Growth" "Sample BSON documents, nested array cardinalities, and update patterns."
  printf '  - %s: %s\n' "Top Queries & Pipelines" "Find queries and aggregation pipelines with sort/filter requirements."
  printf '  - %s: %s\n' "MongoDB Version & Topology" "MongoDB 6.0/7.0/8.0, replica set or sharded cluster, and RAM size."
  printf '  - %s: %s\n' "Consistency Needs" "Read/write concern requirements and multi-document transaction usage."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Refactored BSON document schema with $jsonSchema validator."
  printf '%s\n' "2. [ ] ESR-ordered compound and partial index definitions."
  printf '%s\n' "3. [ ] Optimized aggregation pipeline with early $match/$sort."
  printf '%s\n' "4. [ ] explain('executionStats') report showing IXSCAN and bounded docsExamined."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --playbook)
    printf 'Workflow Playbook for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. Choose Embedding vs Referencing Boundaries"
  printf '   - %s\n' "Embed bounded 1:few subdocuments (e.g., shipping addresses, order line items) when read together."
  printf '   - %s\n' "Reference unbounded 1:many or many:many relationships (e.g., comments, audit logs) in separate collections to avoid exceeding the 16 MB BSON limit and high document-move overhead."
  printf '%s\n' "2. Design ESR Compound Indexes"
  printf '   - %s\n' "Order compound index keys as Equality fields first, Sort fields second, and Range fields last."
  printf '   - %s\n' "Use partialFilterExpression to shrink indexes on sparse or soft-deleted documents."
  printf '%s\n' "3. Optimize Aggregation Pipeline Stages"
  printf '   - %s\n' "Move $match and $project/$unset early to reduce document volume and payload size before $lookup or $group."
  printf '   - %s\n' "Replace $skip + $limit deep pagination with range-based keyset pagination on an indexed field."
  printf '%s\n' "4. Inspect explain('executionStats')"
  printf '   - %s\n' "Run db.collection.explain('executionStats').aggregate(...) and verify totalDocsExamined / nReturned is close to 1."
  printf '   - %s\n' "Eliminate COLLSCAN and blocking in-memory SORT stages."
  printf '%s\n' "5. Apply Schema Validation and Connection Hygiene"
  printf '   - %s\n' "Enforce $jsonSchema validation on collections to catch malformed writes early."
  printf '   - %s\n' "Monitor WiredTiger cache eviction and working-set fit in RAM."
    printf '\nRules & Guardrails:\n'
  printf '  * %s\n' "BSON Hard Limit: Single documents cannot exceed 16 MB; never store unbounded event arrays inside a parent document."
  printf '  * %s\n' "Index Selectivity Ratio: Aim for totalKeysExamined / nReturned <= 10 and totalDocsExamined / nReturned <= 2 for OLTP queries."
  printf '  * %s\n' "ESR Rule: Equality -> Sort -> Range index key order avoids blocking memory sorts."
    ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac

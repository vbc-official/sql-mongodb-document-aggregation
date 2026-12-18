#!/usr/bin/env python3
"""Python runner and input validator for sql-mongodb-document-aggregation."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "064",
  "slug": "sql-mongodb-document-aggregation",
  "title": "MongoDB Document Modeling and Aggregation Pipeline Optimization",
  "description": "Models MongoDB collections using access-pattern-driven embedding vs referencing and optimizes aggregation pipelines with index-backed stages and ESR indexing.",
  "category": "Database & SQL Engineering",
  "language": "en",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Document Shapes & Growth",
      "detail": "Sample BSON documents, nested array cardinalities, and update patterns."
    },
    {
      "field": "Top Queries & Pipelines",
      "detail": "Find queries and aggregation pipelines with sort/filter requirements."
    },
    {
      "field": "MongoDB Version & Topology",
      "detail": "MongoDB 6.0/7.0/8.0, replica set or sharded cluster, and RAM size."
    },
    {
      "field": "Consistency Needs",
      "detail": "Read/write concern requirements and multi-document transaction usage."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Choose Embedding vs Referencing Boundaries",
      "actions": [
        "Embed bounded 1:few subdocuments (e.g., shipping addresses, order line items) when read together.",
        "Reference unbounded 1:many or many:many relationships (e.g., comments, audit logs) in separate collections to avoid exceeding the 16 MB BSON limit and high document-move overhead."
      ]
    },
    {
      "stepTitle": "Design ESR Compound Indexes",
      "actions": [
        "Order compound index keys as Equality fields first, Sort fields second, and Range fields last.",
        "Use partialFilterExpression to shrink indexes on sparse or soft-deleted documents."
      ]
    },
    {
      "stepTitle": "Optimize Aggregation Pipeline Stages",
      "actions": [
        "Move $match and $project/$unset early to reduce document volume and payload size before $lookup or $group.",
        "Replace $skip + $limit deep pagination with range-based keyset pagination on an indexed field."
      ]
    },
    {
      "stepTitle": "Inspect explain('executionStats')",
      "actions": [
        "Run db.collection.explain('executionStats').aggregate(...) and verify totalDocsExamined / nReturned is close to 1.",
        "Eliminate COLLSCAN and blocking in-memory SORT stages."
      ]
    },
    {
      "stepTitle": "Apply Schema Validation and Connection Hygiene",
      "actions": [
        "Enforce $jsonSchema validation on collections to catch malformed writes early.",
        "Monitor WiredTiger cache eviction and working-set fit in RAM."
      ]
    }
  ],
  "rules": [
    "BSON Hard Limit: Single documents cannot exceed 16 MB; never store unbounded event arrays inside a parent document.",
    "Index Selectivity Ratio: Aim for totalKeysExamined / nReturned <= 10 and totalDocsExamined / nReturned <= 2 for OLTP queries.",
    "ESR Rule: Equality -> Sort -> Range index key order avoids blocking memory sorts."
  ],
  "pitfalls": [
    "Storing unbounded arrays (e.g., user activity logs) inside a user document, causing constant document relocation and hitting the 16 MB limit.",
    "Running $lookup before $match in an aggregation pipeline, joining the entire collection before filtering.",
    "Indexing large text or array fields unnecessarily, creating massive multikey indexes that push the working set out of WiredTiger RAM."
  ],
  "checklist": [
    "Refactored BSON document schema with $jsonSchema validator.",
    "ESR-ordered compound and partial index definitions.",
    "Optimized aggregation pipeline with early $match/$sort.",
    "explain('executionStats') report showing IXSCAN and bounded docsExamined."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())

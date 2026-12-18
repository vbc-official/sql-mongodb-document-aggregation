#!/usr/bin/env node
"use strict";

const fs = require("fs");
const path = require("path");

const SKILL_SPEC = {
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
};

function buildTemplate() {
  const tpl = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    tpl[item.field] = "";
  }
  return tpl;
}

function validateInput(payload) {
  const present = [];
  const missing = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const val = payload[item.field];
    if (val === undefined || val === null || String(val).trim() === "") missing.push(item.field);
    else present.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const score = total > 0 ? Math.round((present.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missing.length === 0, readinessPercent: score, presentFields: present, missingFields: missing };
}

function main() {
  const args = process.argv.slice(2);
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const target = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(target, JSON.stringify(buildTemplate(), null, 2) + "\n", "utf8");
    console.log("Created template:", target);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const result = validateInput(JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")));
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  if (args.includes("--checklist")) {
    SKILL_SPEC.checklist.forEach((item, i) => console.log(`${i + 1}. [ ] ${item}`));
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    requiredFields: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (require.main === module) {
  main();
}

module.exports = { SKILL_SPEC, buildTemplate, validateInput };

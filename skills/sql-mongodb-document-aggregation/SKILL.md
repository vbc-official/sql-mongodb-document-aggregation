---
name: sql-mongodb-document-aggregation
description: >-
  Use when: Designing MongoDB document schemas for entities with bounded or unbounded nested arrays. Models MongoDB collections using access-pattern-driven embedding vs referencing and optimizes aggregation pipelines with index-backed stages and ESR indexing. Produces: Refactored BSON document schema with $jsonSchema validator. | Kích hoạt khi cần: Mô hình hóa Document MongoDB và Tối ưu Aggregation Pipeline - Thiết kế collection MongoDB theo mẫu truy cập giữa nhúng và tham chiếu, đồng thời tối ưu aggregation pipelines bằng các stage dùng chỉ mục và quy tắc ESR..
---

# MongoDB Document Modeling and Aggregation Pipeline Optimization (Mô hình hóa Document MongoDB và Tối ưu Aggregation Pipeline)

> **Language Rule / Quy tắc ngôn ngữ:** Respond in the user's language (English or Vietnamese) or bilingually when requested.
> **Category / Danh mục:** Database & SQL Engineering | **Repository:** `vbc-official/sql-mongodb-document-aggregation`
> **VI Summary:** Thiết kế collection MongoDB theo mẫu truy cập giữa nhúng và tham chiếu, đồng thời tối ưu aggregation pipelines bằng các stage dùng chỉ mục và quy tắc ESR.

## 1. When to Use / Khi nào kích hoạt
- Designing MongoDB document schemas for entities with bounded or unbounded nested arrays.
- Fixing slow aggregation pipelines hitting the 100 MB stage memory limit or collection scans (COLLSCAN).
- Preventing 16 MB BSON document limit breaches and excessive working-set RAM usage.

## 2. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn
- Data that is accessed and updated together should be embedded together, provided nested arrays remain bounded.
- Follow the ESR (Equality, Sort, Range) rule for compound MongoDB indexes, just as in relational B-trees.
- Place $match and $sort as early as possible in aggregation pipelines so they use indexes before $lookup, $unwind, or $group.

## 3. Required Inputs / Dữ liệu đầu vào
| Input Field | Requirement & Format |
| :--- | :--- |
| **Document Shapes & Growth** | Sample BSON documents, nested array cardinalities, and update patterns. |
| **Top Queries & Pipelines** | Find queries and aggregation pipelines with sort/filter requirements. |
| **MongoDB Version & Topology** | MongoDB 6.0/7.0/8.0, replica set or sharded cluster, and RAM size. |
| **Consistency Needs** | Read/write concern requirements and multi-document transaction usage. |

## 4. Step-by-Step Workflow / Quy trình thực hiện
### Step 1: Choose Embedding vs Referencing Boundaries
  - Embed bounded 1:few subdocuments (e.g., shipping addresses, order line items) when read together.
  - Reference unbounded 1:many or many:many relationships (e.g., comments, audit logs) in separate collections to avoid exceeding the 16 MB BSON limit and high document-move overhead.

### Step 2: Design ESR Compound Indexes
  - Order compound index keys as Equality fields first, Sort fields second, and Range fields last.
  - Use partialFilterExpression to shrink indexes on sparse or soft-deleted documents.

### Step 3: Optimize Aggregation Pipeline Stages
  - Move $match and $project/$unset early to reduce document volume and payload size before $lookup or $group.
  - Replace $skip + $limit deep pagination with range-based keyset pagination on an indexed field.

### Step 4: Inspect explain('executionStats')
  - Run db.collection.explain('executionStats').aggregate(...) and verify totalDocsExamined / nReturned is close to 1.
  - Eliminate COLLSCAN and blocking in-memory SORT stages.

### Step 5: Apply Schema Validation and Connection Hygiene
  - Enforce $jsonSchema validation on collections to catch malformed writes early.
  - Monitor WiredTiger cache eviction and working-set fit in RAM.

## 5. Rules, Formulas & Guardrails / Quy tắc kiểm soát
- BSON Hard Limit: Single documents cannot exceed 16 MB; never store unbounded event arrays inside a parent document.
- Index Selectivity Ratio: Aim for totalKeysExamined / nReturned <= 10 and totalDocsExamined / nReturned <= 2 for OLTP queries.
- ESR Rule: Equality -> Sort -> Range index key order avoids blocking memory sorts.

## 6. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu
### Common Pitfalls to Avoid
- [!] Storing unbounded arrays (e.g., user activity logs) inside a user document, causing constant document relocation and hitting the 16 MB limit.
- [!] Running $lookup before $match in an aggregation pipeline, joining the entire collection before filtering.
- [!] Indexing large text or array fields unnecessarily, creating massive multikey indexes that push the working set out of WiredTiger RAM.

### Verification Checklist
- [ ] Refactored BSON document schema with $jsonSchema validator.
- [ ] ESR-ordered compound and partial index definitions.
- [ ] Optimized aggregation pipeline with early $match/$sort.
- [ ] explain('executionStats') report showing IXSCAN and bounded docsExamined.

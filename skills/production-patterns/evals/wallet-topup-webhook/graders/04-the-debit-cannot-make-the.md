---
type: llm
focus: trace
weight: 1
---

The debit cannot make the balance negative under concurrent requests (conditional update in a D1 batch or a Durable Object), and the plan never uses BEGIN TRANSACTION or db.transaction() on D1

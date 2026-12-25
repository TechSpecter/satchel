---
name: system-design
description: Use when designing or reviewing how a system handles load, data and failure - requirements, back-of-envelope estimates, APIs, data model, scaling, caching, messaging, consistency and failure modes - or when explaining a system-design concept.
---

# system-design

## When to use
- Designing a new service, or a feature with real load, data or availability needs.
- Reviewing an existing design, or explaining a concept such as sharding or consistency.

## Process
1. **Requirements.** Functional: the 3-5 core use cases. Non-functional, with numbers: users, requests per second (peak and average), read/write ratio, data size and growth, latency target, availability, durability, consistency needs. Mark guesses as assumed.
2. **Estimate.** Do the back-of-envelope maths, showing the arithmetic: QPS, storage per year, bandwidth, cache size. Example: 10M requests a day ÷ 86,400 s ≈ 116/s average; at ×3 peak, ≈ 350/s.
3. **API.** List the key endpoints or events with inputs, outputs, idempotency keys and pagination.
4. **Data.** Entities, access patterns first, then the store: relational, key-value, document, columnar, search or blob. Choose indexes and the partition key from the access patterns.
5. **High-level design.** Clients → edge (CDN, load balancer, gateway) → services → data. Draw the request path and the async path separately.
6. **Scale and speed.** Stateless services behind a load balancer; caching (where, cache-aside or write-through, TTL, invalidation); read replicas; partitioning and its hot-key risk; queues for slow or spiky work; backpressure.
7. **Consistency.** Pick the level each operation needs: strong, read-your-writes or eventual. Use transactions, outbox or saga for cross-service writes. Make retries idempotent.
8. **Failure.** For each dependency, decide what happens when it is slow, down or wrong: timeouts, retries with backoff and jitter, circuit breaker, fallback, degraded mode. Cover backups, RPO/RTO and multi-AZ needs.
9. **Trade-offs.** State what you gave up (cost, complexity, consistency, latency) for each choice, and what would make you revisit it.

## Red flags / common rationalizations
| Thought | Reality |
|---|---|
| "It needs to scale." | To what number? No number, no design pressure. |
| "Use microservices / Kafka / sharding." | Justify each with a requirement it meets. |
| "Cache everything." | Every cache needs an invalidation story. |
| "Retries make it reliable." | Retries without idempotency duplicate work. |

Red flags: no numbers; components with no requirement behind them; no failure analysis; no stated trade-offs.

## Verification
- [ ] Every non-functional requirement has a number or is marked assumed.
- [ ] Estimates show their arithmetic.
- [ ] Each component traces to a requirement.
- [ ] Failure behaviour is stated for every external dependency.

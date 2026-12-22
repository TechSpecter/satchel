---
name: evidence-report
description: Use when presenting findings, recommendations, comparisons, or any claim about code or performance. Backs each claim with file:line, command output, measured numbers or a source URL, and separates observed from inferred from assumed.
---

# evidence-report

## When to use
- Reporting an investigation, review, diagnosis, benchmark, or recommendation.
- Any claim the reader will act on.

## Process
1. Gather evidence before writing: open the file, run the command, count with grep, time it, read the docs.
2. Prefer measuring to reasoning. Use a benchmark, profiler, `grep -c`, `wc`, or a test run when it is cheap.
3. Write each claim with its evidence beside it: `path/file.ext:42`, the command and its output, the number with its unit, or a URL.
4. Tag every claim:
   - **Observed**: you saw it directly (code, output, measurement).
   - **Inferred**: you concluded it from observed facts. Show the step.
   - **Assumed**: you have not checked it. Say what would check it.
5. State uncertainty in plain words ("I could not verify this", "measured once, n=1"). No confidence scores or hedging filler.
6. Lead with the answer, then the evidence. Keep it short.

Format:
```
Finding: <one line>
- Observed: <fact> (src/x.py:42)
- Inferred: <conclusion> because <step>
- Assumed: <thing>; check with <command>
```

## Red flags / common rationalizations
| Thought | Reality |
|---|---|
| "It is probably slow here." | Measure it, or label it assumed. |
| "I remember this API." | Memory is not a source. Open the docs or the code. |
| "Everyone knows this." | Then citing it costs one line. |
| "Sounds more convincing without caveats." | An unverified claim stated as fact is the failure to avoid. |

Red flags: claims with no file:line or output; numbers with no unit or method; "should", "likely", "typically" doing the work of evidence; recalled versions or flags.

## Verification
- [ ] Every claim has a citation or is tagged assumed.
- [ ] Numbers show the command or method that produced them.
- [ ] Observed, inferred, and assumed are visibly separate.
- [ ] Anything unverified says so.

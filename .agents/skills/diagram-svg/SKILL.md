---
name: diagram-svg
description: Use to draw architecture, request-flow, sequence, data-pipeline or deployment diagrams in the ByteByteGo style - colour-coded zones, icons, numbered steps, legend, and animated packets that show which data moves where - as one self-contained SVG/HTML file that opens offline, then validate it with the bundled checker.
---

# diagram-svg

## When to use
- Visualising a system, flow or deployment that has been explained or designed.
- Not for code-level class diagrams of more than ~10 classes. Use a table instead.

## Process
1. **Facts first.** Write a table: node (label, kind) | group or zone | source (`path:line`). Then a table of steps: number, from → to, verb ("POST /orders", "publish OrderCreated"), the data that moves ("order JSON", "OrderCreated event"), source. No source means dashed and assumed.
2. **One story per diagram.** System context, request flow, async/event flow and deployment are separate files. 5-15 nodes each.
3. **Copy** `assets/template.html` (next to this file) to `docs/satchel/diagrams/<name>.html`. Edit only the title, the subtitle and the `<svg>` content, plus the legend and the `moves` list.
4. **Layout.** Use a 40px grid. Flow goes left to right: clients → edge → services → data → external. Layers stack top to bottom. Leave at least 40px gaps. Nodes 160×64, zones padded 24px.
5. **Style** with the template's classes:
   - Zone colour by kind: `z-client`, `z-edge`, `z-service`, `z-data`, `z-async`, `z-external`, `z-infra`.
   - Nodes are `node` with an icon from the template's `<defs>` (user, globe, server, db, queue, cache, cloud, lock, fn).
   - Arrows are `flow`, or `flow async` for dashed async. Every step arrow carries a numbered `step` badge near its start.
   - Labels are 1-3 words; the arrow verb sits in a `note` (max 4 words) next to the badge.
   - Number steps in the order a reader follows the story. Put details (file:line, payload fields, errors) in the `<ol class="moves">` under the SVG, one item per step.
6. **Show the data moving.** Give each step's arrow an `id` and one `<g class="packet" data-step="n">`: a dot labelled with the data itself, not the verb, travelling along that arrow with `animateMotion`.
   - Chain them in story order: `begin="m1.end"`, and the first restarts after the last. Steps that happen in parallel share the same `begin`.
   - A response that matters is its own step with its own arrow back. If the data changes shape on the way, change the label.
   - Speed: about 1.2s for a short arrow, up to 3s for a long one. No scripts, only SVG animation.
   - Only a diagram where nothing flows (a pure deployment or context map) may use `<svg class="static">`; say why.
7. **Legend** maps each zone colour and the async arrow style to its meaning. The subtitle states the scope and "Sources: docs/satchel/<report>.md" or the key files.
8. **Validate.** Run `python3 -I <this-skill-dir>/scripts/check_diagram.py docs/satchel/diagrams/<name>.html`, fix every ERROR, and re-run until it prints OK.
9. **Look at it** if you can render it (a browser or a screenshot tool). Check for crossing arrows, cramped text, and packets that follow the story in order.

## Red flags / common rationalizations
| Thought | Reality |
|---|---|
| "I'll add the boxes everyone has (CDN, cache)." | Only what the code or design has. Otherwise dashed and assumed. |
| "One big diagram shows everything." | It shows nothing. Split by story. |
| "Mermaid is quicker." | Fine as an extra, but the deliverable is the SVG/HTML. |
| "The arrow already shows it." | It shows a link. The packet shows what data moves, when, and in which order. |
| "Arrows are obvious, skip the numbers." | Numbered steps are what make it readable. |

Red flags: unlabeled arrows; more than 15 nodes; external URLs or scripts in the file; overlapping boxes; colours with no legend.

## Verification
- [ ] The checker prints OK (well-formed, no external refs or scripts, numbered steps, legend, no overlapping nodes, one moving packet per step).
- [ ] Every node and step traces to the facts table.
- [ ] Assumed elements are dashed and listed in chat.

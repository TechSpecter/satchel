# Credits

satchel adapts ideas only. No passages were copied. Licences are as stated by each source; fetched 2026-12-22 and 2026-12-24.

| Source | Licence | Idea used | Where |
|---|---|---|---|
| [Ponytail](https://github.com/DietrichGebert/ponytail) (DietrichGebert) | MIT | Ladder of "does it need to exist, reuse, smaller edit, then add"; never cut validation or security | `minimal-change` |
| [Superpowers](https://github.com/obra/superpowers) (obra) | MIT | No completion claim without fresh verification evidence | `verify-done` |
| [Matt Pocock skills](https://github.com/mattpocock/skills) | MIT | Grilling: numbered questions, each with a recommended answer; look things up before asking | `ask-dont-guess` |
| [Addy Osmani agent-skills](https://github.com/addyosmani/agent-skills) | MIT | Skill anatomy: when to use, process, rationalizations, red flags, verification | all skills |
| [Karpathy-inspired guidelines](https://github.com/multica-ai/andrej-karpathy-skills) (multica-ai) | README says MIT; no LICENSE file found | Simplicity first; surgical changes; mention unrelated dead code, do not delete it | `minimal-change` |
| [wshobson/agents](https://github.com/wshobson/agents) | MIT | Impact rating for architecture changes; actionable alerts linked to runbooks; RPO/RTO and cost tagging; full UI state matrix | `software-architect`, `sre`, `cloud-infra`, `designer` |
| [VoltAgent awesome-claude-code-subagents](https://github.com/VoltAgent/awesome-claude-code-subagents) | MIT | Per-role tool allow-lists; error-budget SLOs; production-readiness gate; quick/short/long-term fix grouping; independent deterministic tests | `access` field, `sre`, `security`, `qa` |
| ByteByteGo diagrams (public posts) | n/a | Visual style only: colour-coded zones, icons, numbered flow steps. No assets used | `diagram-svg` |
| [Agent Skills spec](https://agentskills.io/specification) | n/a | SKILL.md frontmatter and size guidance | `.agents/skills/` |
| [AGENTS.md](https://agents.md/) | n/a | Single plain-Markdown rules file | `AGENTS.md` |
| [Building effective agents](https://www.anthropic.com/engineering/building-effective-agents) (Anthropic) | n/a | Find the simplest solution possible | design |

Read and deliberately not adopted:
- **Everything Claude Code** and **Awesome LLM Apps.**
- **The long keyword lists, invented-metric examples and inter-agent JSON protocols** in the two agent collections above. They add length without changing behaviour.

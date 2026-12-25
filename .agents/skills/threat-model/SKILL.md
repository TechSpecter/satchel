---
name: threat-model
description: Use before building or reviewing anything that handles user input, auth, money, personal data or secrets. A lightweight STRIDE threat model per trust boundary, with concrete mitigations and checks in the code.
---

# threat-model

## When to use
- A new feature, endpoint, integration or infra change that crosses a trust boundary.
- A security review of an existing system or diff.

## Process
1. **Assets.** What is worth stealing or breaking: credentials, personal data, money, admin actions, availability.
2. **Boundaries.** List each place data crosses trust: browser → API, service → service, app → database, CI → cloud, user upload → storage, third-party webhook → app. Name the entry-point file for each (`path:line`).
3. **STRIDE per boundary.** For each, ask:
   - **S**poofing: can someone pretend to be another user or service? (authn, token validation, webhook signatures)
   - **T**ampering: can input or data be changed? (validation, injection, integrity checks, signed URLs)
   - **R**epudiation: can an action be denied later? (audit logs with who, what, when)
   - **I**nformation disclosure: can data leak? (authz per object, error messages, logs, caching of private data)
   - **D**enial of service: can it be exhausted? (rate limits, size limits, timeouts, pagination)
   - **E**levation of privilege: can a user reach admin or another tenant? (role checks on every path, IDOR, mass assignment)
4. **Check the code.** For each threat that applies, find the control in the code or mark it missing. Confirm by reading the full path.
5. **Rank.** Likelihood × impact as high, medium or low. Reachable from the internet without auth ranks highest.
6. **Mitigate.** Give a concrete fix per threat, and the test that proves it (hand that to qa).

Output: table of boundary → STRIDE letter → threat → control found (`path:line`) or missing → risk → fix.

## Red flags / common rationalizations
| Thought | Reality |
|---|---|
| "It's internal, so it's safe." | Internal networks get breached. Authn applies there too. |
| "The frontend validates it." | Attackers skip the frontend. |
| "We use an ORM, so no injection." | Raw queries, ordering and filter parameters still leak through. |
| "Only admins can reach it." | Show the check on that exact path. |

Red flags: no named boundaries; threats with no code evidence; mitigations with no test.

## Verification
- [ ] Every boundary has an entry point with `path:line`.
- [ ] All six STRIDE letters were considered per boundary (N/A is fine when stated).
- [ ] Each control found is cited, and each missing control has a fix and a test.

# Identity Governance Design — Zero Trust Baseline (SC-300)

The design behind the Conditional Access policies and automation in this repo.
It covers who gets access to what, under which conditions, and how that access
is governed over time.

## Principles

- **Verify explicitly** — every sign-in is evaluated on identity, device, and risk.
- **Least privilege** — standing admin access is eliminated; privilege is activated on demand via PIM.
- **Assume breach** — legacy auth is blocked, risky sign-ins are challenged, and access is reviewed on a cycle.

## Personas and access tiers

| Persona | Access | Controls applied |
|---|---|---|
| Standard employee | Productivity apps | MFA required; legacy auth blocked |
| Administrator | Privileged roles | MFA **and** compliant/hybrid-joined device; PIM-eligible only |
| Guest / external | Shared resources | MFA required; scoped to specific apps |
| Break-glass account | Emergency only | Excluded from CA; monitored, alerting on use |

## Conditional Access policy matrix

| Policy | Targets | Condition | Control |
|---|---|---|---|
| CA01 | All users | Any sign-in | Require MFA |
| CA02 | All users | Legacy auth clients | Block |
| CA03 | Admin roles | Any sign-in | MFA + compliant/hybrid device |
| CA04 | All users | Sign-in risk medium/high | Require MFA |
| CA05 | Guests/external | Any sign-in | Require MFA |

All five ship in **report-only** mode. The rollout sequence: deploy report-only →
review the Conditional Access sign-in workbook for would-be impact → fix any
breakage (often legacy-auth service accounts) → switch to **enabled**.

> The break-glass account is excluded from every policy so a misconfiguration can
> never lock every administrator out. Its sign-ins trigger an alert.

## Privileged Identity Management (PIM)

- Admin roles are assigned **eligible**, not active — no standing privilege.
- Activation requires MFA, a justification, and a time box (e.g. 8 hours).
- High-impact roles (Global Administrator) additionally require approval.

## Access reviews

- Sensitive groups and privileged roles are reviewed **quarterly**.
- Reviewers are the members' managers; the default decision is **Deny** so
  unreviewed access is removed rather than silently retained.

## Identity Protection

- Sign-in risk drives CA04 (challenge medium/high-risk sign-ins with MFA).
- User-risk policy (configured in Identity Protection) forces a secure password
  change on compromised accounts.

## How this maps to SC-300 exam domains

| SC-300 domain | Covered by |
|---|---|
| Implement identities | Persona/tier model, break-glass strategy |
| Authentication & access management | CA01–CA05, MFA, legacy-auth block |
| Application access | App-scoped CA targeting, guest access controls |
| Identity governance | PIM eligible assignments, quarterly access reviews, risk policies |

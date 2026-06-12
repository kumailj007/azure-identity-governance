# Entra ID Identity Governance — Zero Trust Baseline (SC-300)

A Conditional Access and identity-governance baseline for Microsoft Entra ID, expressed as policy-as-code plus a Microsoft Graph automation script. Demonstrates the **SC-300 (Identity and Access Administrator)** skill set: Conditional Access, MFA, PIM, access reviews, and Identity Protection — designed around Zero Trust.

> **Cert link:** Backs my **SC-300 (Identity and Access Administrator)** knowledge. The policies are authored as Microsoft Graph JSON and provisioned by a PowerShell/Graph script. Applying them requires an Entra ID tenant with admin rights — this repo is the policy-as-code and the design behind it.

---

## What's here

- **`conditional-access-policies.json`** — five Conditional Access policies in Microsoft Graph schema, forming a Zero Trust baseline (MFA for all, block legacy auth, device compliance for admins, risk-based MFA, guest MFA).
- **`Deploy-IdentityGovernance.ps1`** — Microsoft Graph PowerShell that creates those policies and configures a PIM-eligible admin assignment and a recurring access review. Built with `ShouldProcess` so it supports `-WhatIf`.
- **`IDENTITY-DESIGN.md`** — the design: personas, access tiers, the policy matrix, PIM model, access-review cadence, and break-glass strategy.

---

## Design highlights

- **Report-only first.** Every CA policy ships in `enabledForReportingButNotEnforced` so its impact is measured against real sign-ins before enforcement — the safe rollout pattern.
- **Break-glass safety.** An emergency account is excluded from all policies so a misconfiguration can't lock every admin out.
- **No standing privilege.** Admin roles are PIM-*eligible*; access is activated on demand with MFA and justification, not held permanently.
- **Default-deny reviews.** Quarterly access reviews remove unreviewed access automatically rather than retaining it.

---

## How it maps to SC-300 exam domains

| SC-300 domain | Implemented by |
|---|---|
| Implement identities in Entra ID | Persona/access-tier model, break-glass account design |
| Authentication & access management | CA policies, MFA enforcement, legacy-auth block, risk-based access |
| Application access | App-scoped policy targeting, guest/external access controls |
| Identity governance | PIM eligible assignments, quarterly access reviews, Identity Protection risk policies |

---

## Applying it (requires a tenant)

```powershell
Install-Module Microsoft.Graph -Scope CurrentUser
# Review every policy and replace the break-glass placeholder first.
./Deploy-IdentityGovernance.ps1 -WhatIf      # preview, no changes
./Deploy-IdentityGovernance.ps1              # apply (report-only policies)
```

Policies are created in report-only mode; switch them to `enabled` once validated.

---

**Author:** Kumail Janjua

<#
.SYNOPSIS
    Provisions a Zero Trust identity baseline in Microsoft Entra ID:
    Conditional Access policies, a PIM-eligible admin assignment, and a
    recurring access review.

.DESCRIPTION
    Reads conditional-access-policies.json and creates each policy via Microsoft
    Graph, then configures Privileged Identity Management and an access review.

    The CA policies are created in report-only state (their JSON `state` is
    `enabledForReportingButNotEnforced`) so they can be validated against real
    sign-ins before being switched to `enabled` — the standard safe rollout.

.REQUIREMENTS
    - PowerShell 7+
    - Microsoft.Graph module:  Install-Module Microsoft.Graph -Scope CurrentUser
    - An Entra ID tenant and an account with the delegated permissions below.

.NOTES
    This script makes real changes to a tenant. Review every policy and replace
    the <break-glass-account-object-id> placeholders before running. Run against
    a test tenant first.
#>

#Requires -Modules Microsoft.Graph

[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [string] $PolicyFile = "$PSScriptRoot/conditional-access-policies.json",

    # Group whose membership is reviewed, and the admin role made PIM-eligible.
    [string] $ReviewGroupId,
    [string] $AdminPrincipalId
)

# --- Connect with least-privilege scopes -------------------------------------
$scopes = @(
    'Policy.ReadWrite.ConditionalAccess',
    'Policy.Read.All',
    'RoleManagement.ReadWrite.Directory',
    'AccessReview.ReadWrite.All'
)
Connect-MgGraph -Scopes $scopes

# --- 1. Conditional Access policies ------------------------------------------
Write-Host "Creating Conditional Access policies..." -ForegroundColor Cyan
$policies = Get-Content -Raw -Path $PolicyFile | ConvertFrom-Json -AsHashtable

foreach ($policy in $policies) {
    if ($PSCmdlet.ShouldProcess($policy.displayName, 'Create CA policy')) {
        New-MgIdentityConditionalAccessPolicy -BodyParameter $policy
        Write-Host "  created: $($policy.displayName)"
    }
}

# --- 2. PIM: make an admin role eligible (not permanently active) ------------
# Global Reader role template id; eligible assignment means the admin must
# activate (with MFA + justification) rather than holding standing access.
if ($AdminPrincipalId) {
    $roleDefinitionId = 'f2ef992c-3afb-46b9-b7cf-a126ee74c451'  # Global Reader
    $params = @{
        Action           = 'adminAssign'
        Justification    = 'Least-privilege eligible assignment via PIM'
        RoleDefinitionId = $roleDefinitionId
        DirectoryScopeId = '/'
        PrincipalId      = $AdminPrincipalId
        ScheduleInfo     = @{
            StartDateTime = (Get-Date).ToString('o')
            Expiration    = @{ Type = 'noExpiration' }
        }
    }
    if ($PSCmdlet.ShouldProcess($AdminPrincipalId, 'Create PIM eligible assignment')) {
        New-MgRoleManagementDirectoryRoleEligibilityScheduleRequest -BodyParameter $params
        Write-Host "PIM eligible assignment created." -ForegroundColor Green
    }
}

# --- 3. Access review for a group --------------------------------------------
if ($ReviewGroupId) {
    $reviewParams = @{
        displayName             = 'Quarterly access review - sensitive group'
        descriptionForAdmins    = 'Recurring review of group membership'
        scope                   = @{
            '@odata.type' = '#microsoft.graph.accessReviewQueryScope'
            query         = "/groups/$ReviewGroupId/transitiveMembers"
            queryType     = 'MicrosoftGraph'
        }
        reviewers               = @(@{ query = './manager'; queryType = 'MicrosoftGraph' })
        settings                = @{
            mailNotificationsEnabled        = $true
            reminderNotificationsEnabled    = $true
            defaultDecisionEnabled          = $true
            defaultDecision                 = 'Deny'
            instanceDurationInDays          = 14
            recurrence                      = @{
                pattern = @{ type = 'absoluteMonthly'; interval = 3 }
                range   = @{ type = 'noEnd'; startDate = (Get-Date).ToString('yyyy-MM-dd') }
            }
        }
    }
    if ($PSCmdlet.ShouldProcess($ReviewGroupId, 'Create access review')) {
        New-MgIdentityGovernanceAccessReviewDefinition -BodyParameter $reviewParams
        Write-Host "Access review created." -ForegroundColor Green
    }
}

Write-Host "Done. Review CA policies in report-only mode before enforcing." -ForegroundColor Yellow
Disconnect-MgGraph

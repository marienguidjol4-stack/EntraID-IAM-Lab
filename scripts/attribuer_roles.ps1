# attribuer_roles.ps1 - attribue les roles d'administration du lab au moindre privilege
# adm-hugo : User Administrator | adm-awa : Helpdesk Administrator | bg-01 : Global Administrator (urgence)
# Usage (depuis la racine du depot) : .\scripts\attribuer_roles.ps1
# Une seule fois : Install-Module Microsoft.Graph.Identity.Governance -Scope CurrentUser

$domaine = "identitytestlab.onmicrosoft.com"
Connect-MgGraph -Scopes "RoleManagement.ReadWrite.Directory","User.Read.All" -TenantId $domaine -NoWelcome

$attributions = @(
    @{ Login = "adm-hugo"; Role = "User Administrator" },
    @{ Login = "adm-awa";  Role = "Helpdesk Administrator" },
    @{ Login = "bg-01";    Role = "Global Administrator" }
)

foreach ($a in $attributions) {
    $u = Get-MgUser -Filter "userPrincipalName eq '$($a.Login)@$domaine'"
    $r = Get-MgRoleManagementDirectoryRoleDefinition -Filter "displayName eq '$($a.Role)'"
    if (-not $u -or -not $r) { Write-Host "ERREUR : introuvable ($($a.Login) / $($a.Role))" -ForegroundColor Red; continue }

    $existe = Get-MgRoleManagementDirectoryRoleAssignment -Filter "principalId eq '$($u.Id)' and roleDefinitionId eq '$($r.Id)'"
    if ($existe) { Write-Host "Déjà attribué : $($a.Role) -> $($a.Login)"; continue }

    try {
        New-MgRoleManagementDirectoryRoleAssignment -PrincipalId $u.Id -RoleDefinitionId $r.Id -DirectoryScopeId "/" | Out-Null
        Write-Host "Attribué : $($a.Role) -> $($a.Login)"
    }
    catch { Write-Host "ERREUR $($a.Login) : $($_.Exception.Message)" -ForegroundColor Red }
}

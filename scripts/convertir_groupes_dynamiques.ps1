# convertir_groupes_dynamiques.ps1 - passe des groupes affectes en groupes dynamiques
# Lit data\regles-dynamiques.csv (Groupe;Regle) et applique chaque regle au groupe.
# Prerequis : licence Microsoft Entra ID P1 (ou P2, essai compris) dans le tenant.
# Usage (depuis la racine du depot) : .\scripts\convertir_groupes_dynamiques.ps1

$domaine = "identitytestlab.onmicrosoft.com"
Connect-MgGraph -Scopes "Group.ReadWrite.All" -TenantId $domaine -NoWelcome

foreach ($r in (Import-Csv (Join-Path $PSScriptRoot '..\data\regles-dynamiques.csv') -Delimiter ';' -Encoding UTF8)) {
    $g = Get-MgGroup -Filter "displayName eq '$($r.Groupe)'" | Select-Object -First 1
    if (-not $g) { Write-Host "ERREUR : groupe introuvable ($($r.Groupe))" -ForegroundColor Red; continue }
    if ($g.GroupTypes -contains 'DynamicMembership') { Write-Host "Déjà dynamique : $($r.Groupe)"; continue }
    try {
        $types = @($g.GroupTypes) + 'DynamicMembership'
        Update-MgGroup -GroupId $g.Id -GroupTypes $types -MembershipRule $r.Regle -MembershipRuleProcessingState 'On'
        Write-Host "Converti en dynamique : $($r.Groupe)  <-  $($r.Regle)"
    }
    catch { Write-Host "ERREUR $($r.Groupe) : $($_.Exception.Message)" -ForegroundColor Red }
}

Write-Host "`nL'évaluation des règles prend quelques minutes. Vérifier ensuite dans le portail :"
Write-Host "Groups > All groups > (groupe) > Overview : type d'appartenance = Dynamic User, puis l'onglet Members."

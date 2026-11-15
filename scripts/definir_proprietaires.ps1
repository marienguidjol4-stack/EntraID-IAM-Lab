# definir_proprietaires.ps1 - attribue un proprietaire a chaque groupe non privilegie
# Lit data\proprietaires.csv (Groupe;Proprietaire;Type;Note).
# Type = Entra : le compte devient proprietaire du groupe dans Entra ID.
# Type = Documentaire : responsable note dans le CSV uniquement (groupes PRIV-, voir la politique).
# Relancable sans risque. Ne depend pas de la licence P1.
# Usage (depuis la racine du depot) : .\scripts\definir_proprietaires.ps1

$domaine = "identitytestlab.onmicrosoft.com"
Connect-MgGraph -Scopes "Group.ReadWrite.All","User.Read.All" -TenantId $domaine -NoWelcome

foreach ($l in (Import-Csv (Join-Path $PSScriptRoot '..\data\proprietaires.csv') -Delimiter ';' -Encoding UTF8)) {
    if ($l.Type -ne 'Entra') { Write-Host "Documentaire (pas de propriétaire Entra) : $($l.Groupe)"; continue }

    $g = Get-MgGroup -Filter "displayName eq '$($l.Groupe)'" | Select-Object -First 1
    $u = Get-MgUser -UserId "$($l.Proprietaire)@$domaine" -Property Id,AccountEnabled -ErrorAction SilentlyContinue
    if (-not $g -or -not $u) { Write-Host "ERREUR : introuvable ($($l.Groupe) / $($l.Proprietaire))" -ForegroundColor Red; continue }
    if (-not $u.AccountEnabled) { Write-Host "REFUS : $($l.Proprietaire) est désactivé, choisir un autre propriétaire pour $($l.Groupe)" -ForegroundColor Yellow; continue }

    $deja = Get-MgGroupOwner -GroupId $g.Id -All | Where-Object Id -eq $u.Id
    if ($deja) { Write-Host "Déjà propriétaire : $($l.Proprietaire) -> $($l.Groupe)"; continue }

    try {
        New-MgGroupOwnerByRef -GroupId $g.Id -OdataId "https://graph.microsoft.com/v1.0/directoryObjects/$($u.Id)"
        Write-Host "Propriétaire ajouté : $($l.Proprietaire) -> $($l.Groupe)"
    }
    catch { Write-Host "ERREUR $($l.Groupe) : $($_.Exception.Message)" -ForegroundColor Red }
}

# Controle : groupes sans proprietaire dans Entra
Write-Host "`nGroupes sans propriétaire dans Entra :"
Get-MgGroup -All | Where-Object { @(Get-MgGroupOwner -GroupId $_.Id -All).Count -eq 0 } |
    ForEach-Object { "  " + $_.DisplayName }

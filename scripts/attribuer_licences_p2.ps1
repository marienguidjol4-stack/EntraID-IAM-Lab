# attribuer_licences_p2.ps1 - attribue la licence Microsoft Entra ID P2 aux comptes actifs du lab
# Les comptes desactives (departs) ne recoivent pas de nouvelle licence.
# Relancable sans risque : les comptes qui ont deja P2 sont ignores.
# Usage (depuis la racine du depot) : .\scripts\attribuer_licences_p2.ps1
# Une seule fois : Install-Module Microsoft.Graph.Identity.DirectoryManagement -Scope CurrentUser

$domaine = "identitytestlab.onmicrosoft.com"
Connect-MgGraph -Scopes "User.ReadWrite.All","Organization.Read.All" -TenantId $domaine -NoWelcome
if (-not (Get-MgContext)) { Write-Host "ERREUR : connexion à Microsoft Graph impossible, script arrêté" -ForegroundColor Red; return }

$sku = Get-MgSubscribedSku | Where-Object SkuPartNumber -eq "AAD_PREMIUM_P2"
if (-not $sku) { Write-Host "ERREUR : aucune licence Entra ID P2 dans ce tenant" -ForegroundColor Red; return }
$libres = $sku.PrepaidUnits.Enabled - $sku.ConsumedUnits
Write-Host "Licences P2 : $($sku.PrepaidUnits.Enabled) au total, $libres disponibles"

Get-MgUser -All -Filter "accountEnabled eq true" -Property Id,UserPrincipalName,AssignedLicenses |
    Where-Object { $_.AssignedLicenses.SkuId -notcontains $sku.SkuId } |
    ForEach-Object {
        try {
            Set-MgUserLicense -UserId $_.Id -AddLicenses @(@{ SkuId = $sku.SkuId }) -RemoveLicenses @() | Out-Null
            Write-Host "P2 attribuée : $($_.UserPrincipalName)"
        }
        catch { Write-Host "ERREUR $($_.UserPrincipalName) : $($_.Exception.Message)" -ForegroundColor Red }
    }

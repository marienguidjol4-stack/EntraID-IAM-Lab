# exporter_politiques_ca.ps1 - exporte les politiques d'acces conditionnel en JSON (une par fichier)
# Les fichiers vont dans docs\politiques-ca\ ; ils ne contiennent aucun secret (identifiants d'objets seulement).
# Usage (depuis la racine du depot) : .\scripts\exporter_politiques_ca.ps1
# Une seule fois : Install-Module Microsoft.Graph.Identity.SignIns -Scope CurrentUser

$domaine = "identitytestlab.onmicrosoft.com"
Connect-MgGraph -Scopes "Policy.Read.All" -TenantId $domaine -NoWelcome

$dossier = Join-Path $PSScriptRoot '..\docs\politiques-ca'
New-Item -ItemType Directory -Force -Path $dossier | Out-Null

Get-MgIdentityConditionalAccessPolicy -All | ForEach-Object {
    $nom = ($_.DisplayName -replace '[^A-Za-z0-9-]', '_') + '.json'
    $_ | ConvertTo-Json -Depth 10 | Out-File -FilePath (Join-Path $dossier $nom) -Encoding utf8
    Write-Host "Exporté : $nom (état : $($_.State))"
}

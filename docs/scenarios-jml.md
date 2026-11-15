# Scénarios JML : protocole et résultats

Ce document décrit les trois scénarios joués sur le tenant du lab et les résultats attendus. Les groupes `GRP-DEP-*` et `ROLE-Responsable` sont dynamiques ; les groupes `ACC-*` les contiennent, donc les accès suivent automatiquement.

## Règles dynamiques

Chaque règle exige que le compte soit activé (`user.accountEnabled -eq true`) : désactiver un compte le retire de tous ces groupes, et donc des groupes `ACC-` associés.

| Groupe | Règle |
|---|---|
| `GRP-DEP-FIN` / `RH` / `IT` / `VTE` / `ACH` / `JUR` | `(user.department -eq "<code>") -and (user.accountEnabled -eq true)` |
| `ROLE-Responsable` | `(user.jobTitle -startsWith "Responsable") -and (user.accountEnabled -eq true)` |

`ROLE-Support-IT`, `PRIV-*` et `TST-*` restent à appartenance affectée.

## Préparation de la session

```powershell
Connect-MgGraph -Scopes "User.ReadWrite.All","Group.Read.All","GroupMember.Read.All" -TenantId identitytestlab.onmicrosoft.com -NoWelcome
$d = "identitytestlab.onmicrosoft.com"

# Liste les groupes d'un compte, y compris par imbrication (ACC-*)
function Get-Groupes($login) {
    Get-MgUserTransitiveMemberOf -UserId "$login@$d" -All |
        ForEach-Object { $_.AdditionalProperties.displayName } | Sort-Object
}
```

Captures : `docs/captures/S2-<scenario>-avant.png` et `S2-<scenario>-apres.png`. Noter l'heure de l'action et l'heure à laquelle le résultat apparaît.

## Scénario 1 : Joiner (arrivée)

Léa Martin rejoint la Finance.

| | Résultat attendu |
|---|---|
| Avant | Le compte n'existe pas |
| Action | Création du compte, département `FIN`, fonction `Comptable` |
| Après | `ACC-ERP-Finance`, `GRP-DEP-FIN` |

```powershell
$mdp = Read-Host "Mot de passe initial du lab"
New-MgUser -DisplayName "Lea Martin" -UserPrincipalName "lea.martin@$d" -MailNickname "lea.martin" `
    -GivenName "Lea" -Surname "Martin" -JobTitle "Comptable" -Department "FIN" -UsageLocation "FR" `
    -AccountEnabled -PasswordProfile @{ Password = $mdp; ForceChangePasswordNextSignIn = $true }

Get-Groupes lea.martin     # à relancer jusqu'à l'apparition des groupes
```

## Scénario 2 : Mover (promotion)

Thomas Girard, analyste financier, devient responsable financier.

| | Résultat attendu |
|---|---|
| Avant | `ACC-ERP-Finance`, `GRP-DEP-FIN` |
| Action | Fonction `Responsable financier` (département inchangé) |
| Après | `ACC-ERP-Finance`, `ACC-Reporting-Direction`, `GRP-DEP-FIN`, `ROLE-Responsable` |

```powershell
Get-Groupes thomas.girard
Update-MgUser -UserId "thomas.girard@$d" -JobTitle "Responsable financier"
Get-Groupes thomas.girard  # à relancer jusqu'au changement
```

Une mutation entre départements (Emma Rousseau, des Ventes aux Achats) a aussi été jouée le 14/11/2026 ; ses captures n'ayant pas été conservées, le scénario documenté est la promotion.

## Scénario 3 : Leaver (départ)

Antoine Lefebvre quitte l'entreprise.

| | Résultat attendu |
|---|---|
| Avant | `ACC-Achats-Fournisseurs`, `ACC-Reporting-Direction`, `GRP-DEP-ACH`, `ROLE-Responsable` |
| Action | Désactivation du compte et révocation des sessions |
| Après | Aucun groupe |

```powershell
Get-Groupes antoine.lefebvre
Update-MgUser -UserId "antoine.lefebvre@$d" -AccountEnabled:$false
Revoke-MgUserSignInSession -UserId "antoine.lefebvre@$d"   # module Microsoft.Graph.Users.Actions
Get-Groupes antoine.lefebvre
```

## Résultats observés

| Scénario | Compte | Résultat | Délai observé |
|---|---|---|---|
| Joiner | Léa Martin | Conforme : `GRP-DEP-FIN` et `ACC-ERP-Finance` | Moins de 30 secondes |
| Mover | Thomas Girard | Conforme : entrée dans `ROLE-Responsable` et `ACC-Reporting-Direction`, accès Finance conservés | Moins de 30 secondes |
| Leaver | Antoine Lefebvre | Conforme : compte bloqué, sessions révoquées, plus aucun groupe | Moins de 30 secondes |

**Constats**

- Les délais valent pour un tenant d'une vingtaine de comptes. Dans un grand annuaire, l'évaluation des règles dynamiques peut être bien plus longue : la procédure de départ commence donc par la désactivation et la révocation des sessions, immédiates, sans attendre les groupes.
- **Licence conservée au départ.** Le compte désactivé garde sa licence : c'est voulu, pendant une période de rétention de 30 jours, le temps de récupérer les données. Le contrôle des comptes désactivés encore licenciés fait apparaître Antoine Lefebvre seul.
- **Propriété des groupes.** Antoine Lefebvre était le propriétaire naturel des groupes Achats ; ils ont été confiés à Inès Morel par intérim.

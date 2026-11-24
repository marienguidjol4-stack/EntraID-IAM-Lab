# Lab Entra ID : cycle de vie des identités, comptes à privilèges et accès conditionnel

Lab personnel d'IAM sur un tenant Microsoft Entra ID de test, réalisé du 2 au 16 novembre 2026. **Toutes les identités sont fictives** et aucun secret n'est versionné.

## Le problème en entreprise

Une entreprise fictive d'une vingtaine de collaborateurs, répartis en six départements, doit :

- **donner les bons accès dès l'arrivée et les retirer dès le départ**, sans dépendre d'une intervention manuelle oubliée ;
- **protéger ses comptes d'administration**, première cible des attaquants : selon Unit 42 (Palo Alto Networks), près de deux tiers des intrusions analysées dans son rapport 2026 commencent par une attaque fondée sur l'identité, et Sophos relève l'absence de MFA dans 59 % des cas étudiés (rapports d'éditeurs de sécurité) ;
- **garder un accès de secours** qui fonctionne même si une politique de sécurité est mal configurée.

Ce lab montre comment Entra ID répond à ces trois besoins, et où il reste des écarts.

## Résultats

| Mesure | Résultat |
|---|---|
| Cycle de vie automatisé | 3 scénarios (arrivée, promotion, départ) : les accès suivent les attributs du compte, sans modifier un seul groupe à la main. Accès mis à jour en moins de 30 secondes dans les trois cas |
| Départ | Compte bloqué, sessions révoquées, plus aucun accès ; licence conservée volontairement pendant la période de rétention |
| Comptes à privilèges | Comptes `adm-` séparés, rôles au moindre privilège (User Administrator, Helpdesk Administrator) |
| Accès conditionnel | MFA pour tous, MFA pour les administrateurs, authentification héritée bloquée |
| Compte d'urgence | `bg-01` exclu de toutes les politiques ; dernier test le 15/11/2026, aucune politique appliquée |
| Écart mesuré | Les comptes à privilèges utilisent un MFA par notification, non résistant au phishing : la politique CA01, en rapport seul, l'aurait refusé |

## Architecture

Les utilisateurs n'ont jamais de droits directs : ils appartiennent à des groupes de département (`GRP-DEP-`) ou de rôle (`ROLE-`), eux-mêmes membres de groupes d'accès (`ACC-`). Les comptes à privilèges sont isolés dans `PRIV-`. Schéma complet : [`docs/schema-groupes.md`](docs/schema-groupes.md).

| Élément | Convention |
|---|---|
| Comptes standard | `prenom.nom` |
| Comptes d'administration | `adm-prenom` |
| Compte d'urgence | `bg-01` |
| Groupes | `GRP-DEP-`, `ROLE-`, `ACC-`, `PRIV-` (18 groupes) |
| Départements | FIN, RH, IT, VTE, ACH, JUR |

Le modèle d'autorisation (RBAC, ABAC, PBAC), la gestion des comptes à privilèges et la gouvernance des groupes sont décrits dans [`docs/politique-controle-acces.md`](docs/politique-controle-acces.md). Les sigles sont définis dans le [glossaire](docs/glossaire.md).

## Cycle de vie des identités (JML)

Les groupes de département et `ROLE-Responsable` sont **dynamiques** : leur appartenance est calculée à partir du département, de la fonction et de l'état du compte. Chaque règle exige un compte actif, si bien que désactiver un compte retire tous ses accès.

| Scénario | Action | Effet |
|---|---|---|
| Arrivée (Joiner) | Création de Léa Martin, département FIN | Accès Finance attribué automatiquement |
| Promotion (Mover) | Thomas Girard devient responsable financier | Accès au reporting de direction ajouté, accès Finance conservés |
| Départ (Leaver) | Désactivation d'Antoine Lefebvre et révocation de ses sessions | Plus aucun accès |

Protocole, commandes et résultats : [`docs/scenarios-jml.md`](docs/scenarios-jml.md).

## Comptes à privilèges et accès conditionnel

**Rôles.** `adm-hugo` est User Administrator et `adm-awa` Helpdesk Administrator : chacun reçoit un rôle précis plutôt que Global Administrator. Seul le compte d'urgence `bg-01` est Global Administrator.

**Politiques.** À la désactivation des paramètres de sécurité par défaut, Microsoft a créé quatre politiques gérées. Elles ont été conservées comme socle, avec le compte d'urgence exclu de chacune.

| Politique | Créée par | État |
|---|---|---|
| Multifactor authentication for all users | Microsoft | Activée |
| Multifactor authentication for admins | Microsoft | Activée |
| Multifactor authentication for Azure Management | Microsoft | Activée |
| Block legacy authentication | Microsoft | Activée |
| `CA01-MFA-Resistant-Phishing-Comptes-Privilegies` | Lab | Rapport seul |

- Une politique de blocage de l'authentification héritée propre au lab a été abandonnée : elle aurait doublé celle de Microsoft.
- CA01 exige un **MFA résistant au phishing** pour les comptes à privilèges. En rapport seul, elle mesure l'écart sans bloquer personne : il se corrige en équipant ces comptes d'une clé FIDO2 ou d'une passkey, puis en activant la politique.
- Les politiques sont exportées en JSON dans [`docs/politiques-ca/`](docs/politiques-ca/).

## Contenu du dépôt

```
├── README.md
├── .gitignore
├── data/
│   ├── utilisateurs.csv            # comptes fictifs, sans mot de passe
│   ├── groupes.csv                 # groupes de sécurité
│   ├── appartenances.csv           # appartenances (utilisateurs et groupes imbriqués)
│   ├── regles-dynamiques.csv       # règles des groupes dynamiques
│   └── proprietaires.csv           # propriétaire de chaque groupe
├── scripts/
│   ├── importer_utilisateurs.ps1
│   ├── creer_groupes.ps1
│   ├── convertir_groupes_dynamiques.ps1
│   ├── attribuer_roles.ps1
│   ├── definir_proprietaires.ps1
│   └── exporter_politiques_ca.ps1
└── docs/
    ├── politique-controle-acces.md
    ├── scenarios-jml.md
    ├── schema-groupes.md
    ├── glossaire.md
    ├── politiques-ca/              # export JSON des politiques
    └── captures/
```

## Reproduire le lab

**Prérequis** : un tenant Entra ID de test avec une licence Entra ID P1 (groupes dynamiques, accès conditionnel), un compte administrateur, PowerShell et les modules Microsoft Graph.

```powershell
Install-Module Microsoft.Graph.Users, Microsoft.Graph.Groups, Microsoft.Graph.Identity.Governance, Microsoft.Graph.Identity.SignIns -Scope CurrentUser
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass   # limité à la session

.\scripts\importer_utilisateurs.ps1          # demande le mot de passe initial à l'exécution
.\scripts\creer_groupes.ps1
.\scripts\convertir_groupes_dynamiques.ps1
.\scripts\attribuer_roles.ps1
.\scripts\definir_proprietaires.ps1
```

Remplacer la variable `$domaine` par le domaine du tenant. Les scripts peuvent être relancés sans créer de doublons. Les politiques d'accès conditionnel se recréent à partir des fichiers JSON ou des tableaux de la politique.

## Problèmes rencontrés

- **Import en bloc du portail en échec.** Le portail validait le CSV puis refusait l'opération. Microsoft documente cette [limitation des opérations en bloc](https://learn.microsoft.com/fr-fr/entra/fundamentals/bulk-operations-service-limitations) et recommande PowerShell avec Microsoft Graph : le lab est donc entièrement scripté.
- **Exécution de scripts bloquée par Windows.** `Set-ExecutionPolicy -Scope Process` lève le blocage pour la seule session en cours.
- **Politiques créées par Microsoft.** La désactivation des paramètres de sécurité par défaut a fait apparaître quatre politiques actives. Elles ont été analysées, conservées et complétées, plutôt que dupliquées.
- **Licence d'un compte désactivé.** Le compte parti conservait sa licence. C'est la pratique retenue pendant une période de rétention de 30 jours ; un contrôle liste les comptes désactivés encore licenciés.
- **Propriétaire parti.** Le responsable achats était le propriétaire naturel des groupes Achats : ils ont été confiés à un intérim, et le transfert de propriété a été ajouté à la procédure de départ.

## Sécurité et limites

- Aucun mot de passe dans le dépôt : il est saisi à l'exécution, et le fichier d'import du portail est exclu par `.gitignore`.
- Les comptes du lab ont reçu un même mot de passe initial, à changer à la première connexion. À proscrire en production, où l'on préfère un code d'accès temporaire (TAP).
- Un seul compte d'urgence, dont le second facteur est Authenticator. Microsoft recommande au moins deux comptes d'urgence, protégés par une clé FIDO2 ou une authentification par certificat.
- Les rôles sont attribués de façon permanente et à l'échelle du tenant. En production : élévation à la demande (PIM, licence P2) et portée limitée par unité administrative.
- Les délais des groupes dynamiques valent pour un petit tenant ; ils peuvent être bien plus longs dans un grand annuaire.
- Les groupes `ACC-` par département doublent leur groupe de département ; ils illustrent un modèle à deux niveaux, utile seulement quand une ressource est partagée entre départements.

## État du lab

Configuration réalisée et vérifiée du 2 au 16 novembre 2026, sous licence d'essai Entra ID P1. La licence expire le 17/11/2026 : après cette date, les fonctions P1 peuvent cesser de s'appliquer. Les scripts, les données et l'export JSON des politiques permettent de reproduire le lab sur un nouveau tenant.

## Captures

Les preuves sont dans [`docs/captures/`](docs/captures/).

| Étape | Captures |
|---|---|
| Comptes et groupes | [01-erreur-import-portail](docs/captures/01-erreur-import-portail.png), [02-sortie-script-import](docs/captures/02-sortie-script-import.png), [03-liste-utilisateurs](docs/captures/03-liste-utilisateurs.png), [04-fiche-utilisateur](docs/captures/04-fiche-utilisateur.png), [05-sortie-script-groupes](docs/captures/05-sortie-script-groupes.png), [06-liste-groupes](docs/captures/06-liste-groupes.png) |
| Licence et groupes dynamiques | [S2-licences-attribuees](docs/captures/S2-licences-attribuees.png), [S2-conversion-avant](docs/captures/S2-conversion-avant.png) |
| Scénarios JML | [S2-joiner-apres](docs/captures/S2-joiner-apres.png), [S2-mover-avant](docs/captures/S2-mover-avant.png), [S2-mover-apres](docs/captures/S2-mover-apres.png), [S2-leaver-apres](docs/captures/S2-leaver-apres.png), [S2-leaver-revocation](docs/captures/S2-leaver-revocation.png) |
| Rôles et compte d'urgence | [S3-roles-script](docs/captures/S3-roles-script.png), [S3-roles-adm-hugo](docs/captures/S3-roles-adm-hugo.png), [S3-roles-bg01](docs/captures/S3-roles-bg01.png), [S3-bg01-methodes](docs/captures/S3-bg01-methodes.png), [S3-bg01-connexion-ca](docs/captures/S3-bg01-connexion-ca.png), [S3-bg01-rapport-seul](docs/captures/S3-bg01-rapport-seul.png) |
| Accès conditionnel | [S3-security-defaults-off](docs/captures/S3-security-defaults-off.png), [S3-ca-politiques-microsoft](docs/captures/S3-ca-politiques-microsoft.png), [S3-CA01-mfa-exige](docs/captures/S3-CA01-mfa-exige.png), [S3-CA01-journal-ca](docs/captures/S3-CA01-journal-ca.png), [S3-CA01-rapport-seul](docs/captures/S3-CA01-rapport-seul.png), [S3-CA01-methode-auth](docs/captures/S3-CA01-methode-auth.png), [S3-export-json](docs/captures/S3-export-json.png) |
| Gouvernance des groupes | [S3-proprietaires-script](docs/captures/S3-proprietaires-script.png), [S3-proprietaire-ach](docs/captures/S3-proprietaire-ach.png) |

## Sources

Consultées le 09/11/2026.

- [Unit 42 (Palo Alto Networks), Global Incident Response Report 2026 — synthèse ITPro](https://www.itpro.com/security/cyber-attacks/vast-majority-breaches-enabled-preventable-gaps-identity-weaknesses-palo-alto-networks)
- [Sophos, Active Adversary Report 2026 — synthèse IT-Online](https://it-online.co.za/?p=312505)
- [Microsoft Learn — Comptes d'accès d'urgence](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/security-emergency-access)
- [Microsoft Learn — Limitations du service d'opérations en bloc](https://learn.microsoft.com/fr-fr/entra/fundamentals/bulk-operations-service-limitations)

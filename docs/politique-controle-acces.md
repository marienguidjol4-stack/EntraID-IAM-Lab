# Politique de contrôle d'accès et de gestion des comptes à privilèges

Document de référence du lab Entra ID. Il décrit le modèle d'autorisation retenu, la gestion des comptes à privilèges et l'état d'avancement de chaque mesure. Toutes les identités sont fictives. Les sigles sont définis dans le [glossaire](glossaire.md).

**Statuts** : *Réalisé* (mis en place et vérifié), *À réaliser* (prévu dans le plan du lab), *Hors périmètre* (connu, non traité dans le lab).

## 1. Principes

1. **Moindre privilège** : chaque compte reçoit uniquement les accès nécessaires à sa fonction.
2. **Aucun droit direct** : les accès passent par des groupes, jamais par une attribution individuelle.
3. **Séparation des comptes** : un compte d'usage courant n'est jamais un compte d'administration.
4. **Cycle de vie automatisé** : les accès suivent les attributs de l'utilisateur (département, fonction, état du compte).
5. **Traçabilité** : chaque mesure est documentée par une capture ou un export versionné.

## 2. Modèle d'autorisation : RBAC, ABAC et PBAC

Les définitions varient selon les auteurs ; ce sont celles retenues dans ce lab.

| Modèle | Principe |
|---|---|
| **RBAC** (Role-Based Access Control) | Les droits sont attribués à des rôles, puis les rôles aux utilisateurs |
| **ABAC** (Attribute-Based Access Control) | La décision d'accès dépend d'attributs : ceux de l'utilisateur, de la ressource ou du contexte |
| **PBAC** (Policy-Based Access Control) | La décision d'accès est pilotée par des politiques centralisées, évaluées au moment de l'accès |

Le lab combine les trois, chacun à un niveau différent :

| Niveau | Modèle | Mise en œuvre dans le lab | Statut |
|---|---|---|---|
| Structure des droits | RBAC | Groupes `GRP-DEP-`, `ROLE-` et `ACC-` : les utilisateurs appartiennent à des groupes de département ou de rôle, eux-mêmes membres de groupes d'accès | Réalisé |
| Attribution automatique | ABAC | Règles de groupes dynamiques sur `department`, `jobTitle` et `accountEnabled` | Réalisé |
| Conditions de connexion | PBAC | Politiques d'accès conditionnel : MFA pour tous et pour les administrateurs, blocage de l'authentification héritée, MFA résistant au phishing pour les comptes à privilèges (rapport seul) | Réalisé |

**Précision sur l'ABAC.** Un ABAC strict évalue les attributs à chaque décision d'accès. Ici, les attributs servent à calculer l'appartenance aux groupes, et ce sont les groupes qui portent les droits : c'est du RBAC alimenté par des attributs. Microsoft Entra propose aussi des conditions ABAC sur certaines attributions de rôles Azure et des attributs de sécurité personnalisés ; ils sont hors périmètre.

**Pourquoi ce choix.** Un modèle par groupes est simple à auditer, et les attributs rendent l'attribution et le retrait des accès automatiques à l'arrivée, à la mutation et au départ.

## 3. Modèle de groupes

| Préfixe | Rôle | Appartenance |
|---|---|---|
| `GRP-DEP-` | Département (FIN, RH, IT, VTE, ACH, JUR) | Dynamique, selon `department` |
| `ROLE-Responsable` | Responsables de département | Dynamique, selon `jobTitle` |
| `ROLE-Support-IT` | Équipe support IT | Affectée |
| `ACC-` | Accès à une ressource | Affectée ; contient des groupes, jamais d'utilisateurs |
| `PRIV-` | Comptes à privilèges | Affectée |
| `TST-` | Tests | Affectée |

Toutes les règles dynamiques exigent `accountEnabled -eq true` : désactiver un compte le retire de tous ces groupes et des groupes `ACC-` associés. Le schéma est dans [schema-groupes.md](schema-groupes.md), les scénarios JML dans [scenarios-jml.md](scenarios-jml.md).

## 4. Gestion des comptes à privilèges

### 4.1 Règles

- Chaque administrateur dispose d'un compte nominatif distinct de son compte courant, nommé `adm-prenom`.
- Les comptes `adm-` n'ont pas de département : ils ne sont dans aucun groupe dynamique et ne reçoivent pas les accès métier.
- Ils sont membres de `PRIV-Admins-IT` et servent uniquement aux tâches d'administration, sans messagerie ni usage bureautique.
- Les rôles d'administration sont attribués au moindre privilège, à des rôles précis plutôt qu'à Global Administrator.

| Compte | Rôle Entra visé | Justification | Statut |
|---|---|---|---|
| `adm-hugo` | User Administrator | Gérer les comptes et les groupes | Réalisé |
| `adm-awa` | Helpdesk Administrator | Réinitialiser les mots de passe des utilisateurs standard | Réalisé |
| `bg-01` | Global Administrator | Récupération d'urgence uniquement (voir 4.2) | Réalisé |

Dans le lab, les rôles sont attribués directement aux comptes. En production, on utiliserait des groupes pouvant recevoir des rôles (à créer comme tels dès le départ) et une élévation à la demande (voir 4.4).

### 4.2 Compte d'urgence (break-glass) `bg-01`

- **Objet** : rétablir l'accès si les comptes d'administration sont verrouillés (panne MFA, politique d'accès conditionnel mal configurée).
- **Exclusion** : `bg-01` est membre de `PRIV-BreakGlass`, groupe exclu de toutes les politiques d'accès conditionnel (CA01 et les quatre politiques gérées par Microsoft), pour qu'une erreur de politique ne puisse pas le bloquer.
- **Usage** : uniquement en urgence, sans lien avec une personne, sans messagerie ni Teams.
- **Authentification** : l'exclusion de l'accès conditionnel ne dispense pas du MFA imposé par Microsoft sur les portails d'administration. La pratique recommandée est une clé d'accès FIDO2 ou une authentification par certificat.
- **Contrôle** : test de connexion au moins tous les 90 jours et consultation des journaux de connexion après chaque utilisation.
- **Dernier test** : 15/11/2026 ; connexion réussie, aucune politique d'accès conditionnel appliquée. Prochain test avant le 13/02/2027.

Limites du lab : un seul compte d'urgence au lieu de deux ou plus ; son second facteur est Microsoft Authenticator, faute de clé FIDO2 matérielle.

### 4.3 Accès conditionnel

À la désactivation des paramètres de sécurité par défaut, Microsoft a créé quatre politiques gérées, actives d'emblée. Leur état et leurs identités incluses ou exclues sont modifiables. Elles forment le socle ; la politique CA01 ajoute l'exigence propre aux comptes à privilèges.

| Politique | Créée par | Cible | Exclusion | État | Rôle |
|---|---|---|---|---|---|
| Multifactor authentication for all users | Microsoft | Tous les utilisateurs | `PRIV-BreakGlass` | Activée | MFA pour tous |
| Multifactor authentication for admins | Microsoft | Rôles d'administration | `PRIV-BreakGlass` | Activée | MFA pour les rôles privilégiés |
| Multifactor authentication for Azure Management | Microsoft | Gestion Azure | `PRIV-BreakGlass` | Activée | MFA sur les outils d'administration Azure |
| Block legacy authentication | Microsoft | Tous les utilisateurs | `PRIV-BreakGlass` | Activée | Blocage des protocoles sans MFA |
| `CA01-MFA-Resistant-Phishing-Comptes-Privilegies` | Lab | `PRIV-Admins-IT` | `PRIV-BreakGlass` | Rapport seul | Exiger un MFA résistant au phishing |

**Décisions**

- **Pas de politique de blocage de l'authentification héritée propre au lab** : elle aurait doublé « Block legacy authentication ». Empiler des politiques redondantes rend la revue plus difficile.
- **CA01 exige une force d'authentification « MFA résistant à l'hameçonnage »**, et non un simple MFA, déjà imposé à tous. Elle reste en rapport seul.

**Écart mesuré.** Les journaux de connexion montrent CA01 en échec pour `adm-hugo` : son second facteur, une notification Authenticator, n'est pas résistant au phishing. Correction : enregistrer une clé FIDO2 ou une passkey pour chaque compte à privilèges, puis activer CA01.

Toutes les politiques sont exportées en JSON dans `docs/politiques-ca/`.

### 4.4 Revue et élévation

| Mesure | Statut |
|---|---|
| Revue trimestrielle des membres de `PRIV-Admins-IT` et des attributions de rôles | Procédure définie (manuelle) ; première revue à planifier |
| Élévation de privilèges à la demande (PIM) | Hors périmètre : licence P2 |
| Revues d'accès automatisées | Hors périmètre : licence P2 |
| Alerte à chaque connexion de `bg-01` | Hors périmètre |

### 4.5 Réinitialisation par le helpdesk

L'ingénierie sociale du helpdesk est un vecteur d'attaque courant : un attaquant se fait passer pour un collaborateur pour obtenir une réinitialisation de mot de passe ou de MFA. Avant toute réinitialisation :

1. Rappeler le demandeur sur le numéro enregistré dans l'annuaire, jamais sur celui qu'il donne.
2. Vérifier son identité auprès de son manager, ou par un code envoyé à sa méthode déjà enregistrée.
3. Pour un compte à privilèges, faire valider la réinitialisation par un second administrateur.
4. Préférer un code d'accès temporaire (TAP) à durée courte plutôt qu'un mot de passe communiqué oralement.
5. Journaliser la demande : demandeur, vérification réalisée, opérateur.

Dans le lab, le rôle Helpdesk Administrator d'`adm-awa` ne permet pas de réinitialiser le mot de passe d'un administrateur, ce qui limite déjà l'impact d'une demande frauduleuse.

## 5. Gouvernance des groupes

Un groupe mal gouverné devient un accès que personne ne sait expliquer. Les règles suivantes limitent la prolifération des groupes et gardent chaque appartenance justifiable.

### 5.1 Règles

1. **Création justifiée** : un groupe n'est créé que s'il porte un accès, une règle dynamique ou une exclusion que rien d'autre ne porte. Sinon, on réutilise un groupe existant.
2. **Propriétaire nommé** : chaque groupe a un responsable, le manager du périmètre concerné. Il répond de l'usage du groupe et valide sa revue.
3. **Cas des groupes privilégiés** : les groupes `PRIV-` n'ont aucun propriétaire dans Entra ID, car un propriétaire peut modifier les membres et s'attribuer ainsi des privilèges. Leur responsable est seulement consigné dans `data/proprietaires.csv` ; leurs membres sont gérés par les administrateurs.
4. **Revue annuelle** : chaque propriétaire confirme l'usage de ses groupes ; un groupe vide, sans usage ou sans propriétaire actif est supprimé.
5. **Groupes temporaires** : un groupe de test (`TST-`) a une date de fin et est supprimé après usage.

### 5.2 Procédure de départ (complément)

Le scénario Leaver a révélé deux points que la désactivation du compte ne traite pas :

| Point | Mesure | Statut |
|---|---|---|
| Licence | La licence est conservée pendant une période de rétention fixée par la politique interne (30 jours dans le lab), le temps de récupérer les données, puis retirée. Les comptes désactivés encore licenciés sont listés à chaque revue | Licence conservée (période de rétention en cours) |
| Propriété des groupes | Le responsable achats parti était le propriétaire naturel des groupes Achats : ils ont été confiés à un intérim. À l'avenir, le transfert de propriété se fait avant la désactivation du compte | Réalisé |

Amélioration possible : attribuer les licences par groupe (P1), pour automatiser leur retrait à la fin de la période de rétention.

### 5.3 Constats sur le modèle actuel

| Constat | Décision |
|---|---|
| 18 groupes pour une vingtaine de comptes | Ratio élevé, assumé pour la démonstration ; à surveiller |
| Les 6 groupes `ACC-` par département contiennent chacun un seul groupe de département et doublent la structure | À fusionner tant qu'aucune ressource n'est partagée entre départements ; conservés dans le lab pour illustrer le modèle à deux niveaux |
| `TST-CA-Pilote` | Supprimé à la fin du Sprint 3 (groupe temporaire devenu inutile) |

## 6. Données et secrets

- Aucun mot de passe n'est versionné : il est saisi à l'exécution des scripts.
- Les comptes du lab partagent un même mot de passe initial, à changer à la première connexion. C'est acceptable en lab, à proscrire en production.

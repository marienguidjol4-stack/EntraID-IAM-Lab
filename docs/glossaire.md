# Glossaire

Sigles et termes utilisés dans le dépôt, avec leur sens dans ce lab.

## Sigles

| Sigle | Signification | Dans ce lab |
|---|---|---|
| ABAC | Attribute-Based Access Control (contrôle d'accès basé sur les attributs) | Règles de groupes dynamiques sur le département, la fonction et l'état du compte |
| ACC | Accès | Préfixe des groupes d'accès à une ressource |
| ACH | Achats | Code de département |
| ADM | Administration | Préfixe `adm-` des comptes d'administration |
| CA | Conditional Access (accès conditionnel) | Politiques évaluées à la connexion |
| CBA | Certificate-Based Authentication (authentification par certificat) | Méthode recommandée pour le compte d'urgence |
| CRM | Customer Relationship Management (gestion de la relation client) | Ressource fictive `ACC-CRM-Ventes` |
| CSV | Comma-Separated Values (valeurs séparées par un séparateur) | Fichiers de données du dépôt, séparés par des points-virgules |
| DEP | Département | Préfixe `GRP-DEP-` |
| ERP | Enterprise Resource Planning (progiciel de gestion intégré) | Ressource fictive `ACC-ERP-Finance` |
| FIDO2 | Fast IDentity Online 2 | Standard d'authentification sans mot de passe par clé de sécurité (passkey) |
| FIN | Finance | Code de département |
| GRP | Groupe | Préfixe des groupes de département |
| IAM | Identity and Access Management (gestion des identités et des accès) | Sujet du lab |
| IT | Information Technology (informatique) | Code de département |
| JML | Joiner, Mover, Leaver (arrivée, mutation, départ) | Cycle de vie des identités, joué au Sprint 2 |
| JSON | JavaScript Object Notation | Format d'export des politiques d'accès conditionnel |
| JUR | Juridique | Code de département |
| MFA | Multi-Factor Authentication (authentification multifacteur) | Exigée pour tous par les politiques Microsoft ; résistante au phishing visée pour les comptes à privilèges |
| P1 / P2 | Niveaux de licence Microsoft Entra ID Premium | P1 : groupes dynamiques, accès conditionnel. P2 : en plus PIM et revues d'accès |
| OAuth 2.0 | Protocole d'autorisation par jetons | Base de l'authentification moderne, compatible avec le MFA |
| PBAC | Policy-Based Access Control (contrôle d'accès basé sur des politiques) | Politiques d'accès conditionnel |
| PIM | Privileged Identity Management (gestion des identités à privilèges) | Élévation de rôle à la demande, hors périmètre |
| PRIV | Privilégié | Préfixe des groupes de comptes à privilèges |
| RBAC | Role-Based Access Control (contrôle d'accès basé sur les rôles) | Structure des groupes `GRP-DEP-`, `ROLE-` et `ACC-` |
| RH | Ressources humaines | Code de département |
| SKU | Stock Keeping Unit (référence produit) | Identifiant d'une licence, par exemple `AAD_PREMIUM` pour Entra ID P1 |
| SIRH | Système d'information des ressources humaines | Ressource fictive `ACC-SIRH-RH` |
| SoD | Segregation of Duties (séparation des tâches) | Comptes d'administration distincts des comptes courants |
| TAP | Temporary Access Pass (code d'accès temporaire) | Alternative à un mot de passe initial commun en production |
| TST | Test | Préfixe des groupes de test |
| UPN | User Principal Name (nom d'utilisateur principal) | Identifiant de connexion `prenom.nom@domaine` |
| VTE | Ventes | Code de département |

## Termes

| Terme | Définition |
|---|---|
| Authentification héritée | Anciens protocoles (POP3, IMAP, SMTP AUTH, ActiveSync en authentification de base) qui n'envoient qu'un identifiant et un mot de passe, sans MFA possible |
| Break-glass (compte d'urgence) | Compte réservé à la récupération d'accès, exclu des politiques d'accès conditionnel (`bg-01`) |
| Force d'authentification | Réglage de l'accès conditionnel qui impose une catégorie de méthodes, par exemple « MFA résistant à l'hameçonnage » |
| Groupe dynamique | Groupe dont l'appartenance est calculée par une règle sur les attributs des comptes |
| MFA résistant au phishing | Second facteur lié au site légitime (clé FIDO2, passkey), qu'un faux site ne peut pas relayer |
| Microsoft Graph | Interface de programmation de Microsoft utilisée par les scripts PowerShell du lab |
| Moindre privilège | Principe selon lequel un compte ne dispose que des droits strictement nécessaires |
| Paramètres de sécurité par défaut | Règles fixes de Microsoft (MFA, blocage de l'authentification héritée), incompatibles avec l'accès conditionnel |
| Période de rétention | Délai pendant lequel un compte parti garde sa licence, le temps de récupérer ses données |
| Politique gérée par Microsoft | Politique d'accès conditionnel créée par Microsoft ; non supprimable, mais son état et ses exclusions sont modifiables |
| Propriétaire de groupe | Responsable d'un groupe : il en justifie l'usage et valide sa revue |
| Rapport seul (report-only) | Mode d'une politique d'accès conditionnel qui journalise son effet sans l'appliquer |
| Révocation des sessions | Invalidation des jetons d'un compte, pour couper aussi les sessions déjà ouvertes |
| Tenant | Instance Microsoft Entra ID d'une organisation (ici un tenant de test) |

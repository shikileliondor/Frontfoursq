# Restructuration — plan d'implémentation front

Pour : développeur front / IA qui reprend. Lire d'abord [ia.md](../ia.md) (architecture, règles).
Constat fait le 26/11/2026 sur l'API de production.

## Ce qui existe déjà et se réutilise

- Thème, composants (`AppCard`, `PageHeader`, `QuickAction`, `InfoRow`, squelettes, états
  vide/erreur), `CoverImage`, `ExternalActions` (appel, WhatsApp, itinéraire).
- Repositories + providers Riverpod : `news`, `events`, `churches`, `home`, `notifications`.
- Fiche église complète (`ChurchDetailPage`) : base de « Mon église ».
- Liste/recherche d'églises (`ChurchesPage`) : base de l'annuaire et de l'étape 2.
- Onboarding + redirection go_router (`onboardingControllerProvider`) : à étendre.
- Enregistrement FCM (`NotificationRegistrationService`, `POST /devices`) : accepte déjà
  `churchId`, jamais renseigné aujourd'hui.

## Ce que l'API fournit (vérifié)

| Besoin                    | Endpoint                                   | État                                  |
| ------------------------- | ------------------------------------------ | ------------------------------------- |
| Liste des districts       | `GET /districts?per_page=50`               | ✅ 12 districts, `churches_count`     |
| Églises d'un district     | `GET /churches?district_id=…`              | ✅ filtre OK                          |
| Accueil personnalisé      | `GET /home?for_church_id=…`                | ✅ `church` renseigné, `banners` présent |
| Actualités personnalisées | `GET /news?for_church_id=…`                | ✅ National + district + église       |
| Événements personnalisés  | `GET /events?for_church_id=…`              | ✅ idem                               |
| Notifications             | `GET /notifications?for_church_id=…`       | ✅ idem ; sans église : National seul |
| Rattachement appareil     | `POST /devices` avec `church_id`           | ✅ le serveur déduit le district      |
| Bannières seules          | `GET /banners`                             | ❌ pas d'endpoint public : passer par `/home` |

**Le backend n'a pas besoin de correction.** À savoir :
- Église inconnue ou inactive dans `for_church_id` : traitée comme « aucune église » (voulu).
- Sans `for_church_id`, `/home` et `/notifications` renvoient le National seul, mais `/news` et
  `/events` renvoient tout : **pour un visiteur, envoyer `scope=NATIONAL`**.
- « Mon église » : actualités et événements locaux via `church_id=…` (filtres existants).

Données : 15 églises sur 17 sont dans « Rattachements à confirmer » et 10 districts sont vides —
le parcours de choix sera pauvre tant que l'admin n'est pas rempli. Niangon Révélation est bien
dans « District de la Côtière ».

## Travail front, dans l'ordre

1. **Préférences locales** — `features/membership/` : `Membership {districtId, districtName,
   churchId, churchName}` en `Notifier` persisté dans `shared_preferences`. Visiteur = sans église.
   Remplace le booléen d'onboarding comme critère de redirection (garder les slides existants).
2. **Parcours 2 étapes** — routes `/setup/district` et `/setup/church`. Recherche locale
   (réutiliser `normalizeForSearch`), indicateur « 1/2 », « 2/2 », boutons Continuer / Terminer,
   lien « Je découvre Foursquare » (visiteur → accueil national). Aucune valeur codée en dur.
3. **Personnalisation** — ajouter `for_church_id` à `/home`, `/news`, `/events`, `/notifications`
   quand une église est choisie, `scope=NATIONAL` sur `/news` et `/events` pour un visiteur ; les
   providers `watch` le membership pour se recharger seuls au changement d'église.
4. **Ciblage push** — au changement d'église, relancer `POST /devices` avec `church_id`
   (le service existant le gère déjà) ; `null` pour un visiteur.
5. **En-tête** — « Foursquare CI », dessous icône localisation + nom de l'église + chevron
   (ouvre le parcours de changement), à droite cloche (existante) + paramètres.
6. **Onglets** — Accueil, Actualités, Événements, **Mon église** (remplace « Églises »).
   Mon église = `ChurchDetailPage` de l'église choisie + sections actualités et événements
   locaux (filtrés sur `church_id`) ; visiteur → invitation à choisir ou à parcourir l'annuaire.
7. **Annuaire** — l'actuelle `ChurchesPage` devient une route `/directory` ouverte depuis
   l'accueil (carte « Trouver une église »), avec filtre par district ; consultation sans
   changer de rattachement.
8. **Tap notification push** — dans `main.dart`, router `news_id` → `/article/{id}`,
   `event_id` → `/event/{id}` (garder la cible si le routeur n'est pas encore prêt).
9. **Paramètres** — `/settings` : mon district / mon église, changer, politique de
   confidentialité (URL à fournir), à propos, version (`package_info_plus`).
10. **Zone** — retirer `Scope.zone` (filtre Actualités, couleurs, pastilles) et toute mention.
11. **Icônes** — passer à `lucide_icons_flutter` (style contour) partout, en remplaçant les
    `Icons.*` un par un.

## Points d'attention

- Ne jamais coder Niangon Révélation : le pilote = l'église que l'utilisateur choisit.
- Tests : à réécrire (imports `package:mon_app` cassés, package = `FoursquareCiv`).
- Ne pas pousser sur `main` sans accord ; travailler sur une branche.
- Rien de l'actuelle refonte n'est encore commité : commencer par un commit de base.

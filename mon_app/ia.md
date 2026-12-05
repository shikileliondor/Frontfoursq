# Foursquare Côte d'Ivoire — application mobile

Guide de reprise pour un développeur ou une IA. À lire avant de toucher au code.

## En bref

Application Flutter de l'Église Évangélique Internationale Foursquare Côte d'Ivoire : actualités,
événements, annuaire des églises et notifications push. Tout le contenu vient de l'API Laravel
`https://api.studiobeyam.net/api/v1` (repo séparé, documentée dans [Docs/api.md](Docs/api.md) et
[Docs/front.md](Docs/front.md)).

**Règle n°1 : l'app n'affiche que des données lues dans l'API.** Aucune donnée de démo, aucun
repli inventé. Un champ absent n'est pas affiché ; une liste vide affiche un état vide honnête ;
une erreur réseau affiche « Connexion impossible » avec un bouton Réessayer.

## Stack

| Élément        | Choix                                                                    |
| -------------- | ------------------------------------------------------------------------ |
| Flutter / Dart | Flutter 3.47 (stable), Material 3                                        |
| État           | `flutter_riverpod` 3.x (`Provider`, `FutureProvider`, `Notifier`)        |
| Navigation     | `go_router` 18 (`StatefulShellRoute.indexedStack` pour les 4 onglets)    |
| Réseau         | `http`, via `ApiClient` ([lib/core/network/api_client.dart](lib/core/network/api_client.dart)) |
| Liens externes | `url_launcher` (appel, WhatsApp `wa.me`, Google Maps, e-mail, web)       |
| Push           | `firebase_messaging` + `flutter_local_notifications` (dans `main.dart`)  |
| Stockage local | `shared_preferences` (onboarding vu, dernière visite des notifications)  |
| Police         | Plus Jakarta Sans, embarquée dans `assets/fonts/` (licence OFL incluse)  |

## Lancer

```bash
flutter pub get
flutter run                                   # pointe la production par défaut
flutter run --dart-define=API_BASE_URL=http://192.168.1.12:8000/api/v1   # API locale
flutter analyze lib                           # doit rester à « No issues found »
```

Téléphone en Wi-Fi (Android 11+) : Options développeur → Débogage sans fil →
`adb pair IP:PORT CODE`, puis `adb connect IP:PORT_CONNEXION` (voir `adb mdns services`).
La connexion Wi-Fi décroche souvent : un câble USB est plus stable.

## Identifiants

| Quoi                     | Valeur                                                            |
| ------------------------ | ----------------------------------------------------------------- |
| Package Android          | `net.studiobeyam.foursquareci` (définitif dès la publication Play Store) |
| Projet Firebase (Android)| `foursquaremobileapi` — `android/app/google-services.json` + `lib/firebase_options.dart` |
| Nom affiché              | « Foursquare CI »                                                 |
| Nom du package Dart      | `FoursquareCiv` (dans `pubspec.yaml`)                             |

⚠️ iOS, web et macOS pointent encore l'ancien projet Firebase `foursquare-16e29` et le bundle
`com.example.monApp`. À migrer avant toute publication iPhone.

## Architecture

```
lib/
  main.dart                  Firebase, notifications locales, enregistrement FCM, runApp
  app/
    app.dart                 MaterialApp.router + thème
    router.dart              routes go_router + redirection onboarding
    routes.dart              chemins (AppRoutes.home, AppRoutes.article(id)…)
    app_shell.dart           barre d'onglets, retour Android → Accueil, refresh notifs au retour
    theme/app_colors.dart    palette, rayons, ombres
    theme/app_theme.dart     ThemeData
  core/
    domain/scope.dart        niveau d'Église : national, district, zone, église
    network/api_client.dart  GET + enveloppe {success, data, meta}, décodage UTF-8 forcé
    network/json.dart        lecture tolérante (readString, readDate, readMediaUrl, plainText…)
    formatting/formatters.dart  dates en français, joinNonEmpty, recherche sans accents
    presentation/
      ui.dart                composants : AppCard, Pill, ScopePill, PageHeader, SectionHeader,
                             DateBadge, InfoRow, QuickAction, EmptyState, ErrorState, DetailTopBar
      cover_image.dart       image distante : affiche entière sur fond flouté (showWhole)
      skeleton.dart          squelettes de chargement animés (Shimmer, Bone, …)
      external_actions.dart  appel / WhatsApp / itinéraire / e-mail / web
      refreshable_scroll_view.dart  tirer pour rafraîchir
  features/<fonctionnalité>/
    data/<x>_repository.dart     appels API + parsing JSON + providers Riverpod
    domain/models/<x>.dart       modèles immuables, champs optionnels = nullable
    presentation/pages|widgets   écrans
```

Fonctionnalités : `home`, `news`, `events`, `churches`, `notifications`, `onboarding`, `devices`.
Les providers sont déclarés en tête du fichier repository de chaque fonctionnalité.

## Navigation

| Route            | Écran                                  |
| ---------------- | -------------------------------------- |
| `/onboarding`    | présentation au premier lancement      |
| `/home`          | onglet Accueil                         |
| `/news`          | onglet Actualités (filtre par niveau)  |
| `/events`        | onglet Événements (À venir / Passés)   |
| `/churches`      | onglet Églises (recherche locale)      |
| `/article/:id`   | détail actualité (recharge le contenu complet) |
| `/event/:id`     | détail événement                       |
| `/church/:id`    | fiche église                           |
| `/notifications` | liste des notifications envoyées       |

Les pages détail reçoivent l'objet de la liste par `extra` pour s'afficher sans attendre ; sans
`extra` (lien profond), elles le chargent par identifiant.

## API utilisée

| Endpoint                    | Usage                                                         |
| --------------------------- | ------------------------------------------------------------- |
| `GET /home`                 | accueil : `featured_news`, `latest_news`, `featured_event`, `upcoming_events` |
| `GET /news`, `/news/{id}`   | liste (sans `content`) et détail (avec `content`)             |
| `GET /events`, `/events/{id}` | tous les événements, triés côté app via `time_status`       |
| `GET /churches`, `/churches/{id}` | annuaire complet, paginé (`meta.last_page`)             |
| `GET /notifications`        | notifications envoyées (titre, texte, type, `news_id`/`event_id`, `sent_at`) |
| `POST /devices`             | enregistrement du token FCM                                   |

Détail et identifiant acceptent l'`id` (UUID) ou le `slug`.

## Design

Style « néobanque » épuré (référence demandée : Djamo) : fond gris très clair, cartes blanches
arrondies à ombre douce, titres courts, beaucoup d'air.

- Couleurs du logo : rouge (croix) = action principale ; bleu, jaune doré, violet = niveaux.
- Niveaux : National rouge, District bleu, Zone doré, Église violet (`AppColors.scope`).
- Les affiches sont montrées en entier (`CoverImage(showWhole: true)`), jamais rognées, titre
  sous l'image.
- Chargement des listes : squelettes animés ; pages détail ouvertes par lien : spinner.
- Textes affichés en français avec accents ; commentaires de code en français sans accents.

## Notifications

- Push : FCM HTTP v1 côté serveur. L'app enregistre son token via `POST /devices` au démarrage.
- Cloche (en haut de chaque onglet) : lit `GET /notifications`. Pastille = notifications
  envoyées après la dernière visite de la page (date stockée dans `shared_preferences`).

## État actuel et chantiers ouverts

1. **Signature release** : la release est signée avec la clé d'upload décrite dans
   `android/key.properties` (ignoré par git ; le `.jks` est dans `C:\Users\morel\keystores\`).
   Sans ce fichier, Gradle retombe sur la clé debug et le Play Store refusera le bundle.
   Perdre la clé ou son mot de passe oblige à demander une réinitialisation de la clé d'upload
   à Google : les sauvegarder ensemble.
2. **Firebase Analytics coupé** : le SDK est inclus mais désactivé
   (`firebase_analytics_collection_deactivated` dans `AndroidManifest.xml`,
   `FIREBASE_ANALYTICS_COLLECTION_DEACTIVATED` dans `ios/Runner/Info.plist`), car la politique
   de confidentialité ne cite Google que pour les notifications. Pour l'activer : mettre à jour la
   politique (nouvelle `privacyPolicyVersion`) et la fiche « Sécurité des données » du Play
   Store, activer Google Analytics dans le projet Firebase `foursquaremobileapi`, puis retirer
   ces deux clés. L'identifiant publicitaire reste coupé (pas de publicité).
3. **iOS** : identifiant `com.example.monApp`, projet Firebase `foursquare-16e29`. Non publiable
   en l'état ; seul Android part sur le store.

## Côté serveur (hors de ce repo)

- `APP_DEBUG=true` en production : à passer à `false` (fuite de secrets sur erreur 500).
  Une 404 ne montre pas de trace (vérifié le 2026-12-05) ; la 500 reste à contrôler dans `.env`.
- Formations : `GET /courses/{id}` renvoie `documents: []` alors qu'un PDF est publié dans
  l'admin (vérifié le 2026-12-05, sans cache). L'app affiche les documents dès qu'ils arrivent.
- Le serveur doit utiliser la clé de compte de service du projet Firebase `foursquaremobileapi`,
  sinon les push vers les nouveaux appareils échouent.
- `APP_URL` contient `www.` alors que l'app appelle `api.studiobeyam.net` sans `www`.
- Données à compléter dans l'admin : églises sans horaires, pasteur ni photo (15 sur 17 sans
  adresse, district « Rattachements à confirmer »), actualités sans `published_at`, aucun
  événement à venir. L'app paraît vide tant que ce n'est pas rempli — c'est voulu.

## Édition pilote REVAPP (une seule église)

Un seul code pour deux éditions, choisies au build :

```bash
flutter build appbundle --dart-define-from-file=config/revapp.json   # REVAPP, pilote Niangon Révélation
flutter build appbundle                                              # app nationale, toutes les églises
```

- La config ([config/revapp.json](config/revapp.json)) est lue dans
  [lib/core/config/app_edition.dart](lib/core/config/app_edition.dart). Le nom sous l'icône Android vient de
  `APP_NAME`, via [android/app/build.gradle.kts](android/app/build.gradle.kts).
- **Pas de rattachement** : seule REVAPP est mise en ligne. Après l'accueil, l'app s'ouvre
  directement sur l'église du build (`MembershipController.build`), sans écran de choix ni
  « Changer d'église » ; rien n'est enregistré sur le téléphone.
- L'église n'est déclarée au serveur (`church_id` de `POST /devices`, nécessaire aux
  notifications d'église et de district) que si l'utilisateur accepte les notifications. La
  question le dit, et l'accord `CHURCH_PERSONALIZATION` est enregistré ou retiré avec
  `PUSH_NOTIFICATIONS` (`PrivacyRepository.setPushNotifications` / `deviceChurchId`).
- Même identifiant Play Store (`net.studiobeyam.foursquareci`) : la version nationale sera une
  mise à jour de REVAPP. Les utilisateurs de REVAPP n'ayant rien enregistré, ils passeront
  alors par le choix de l'église.
- ⚠️ Un build sans le fichier donne l'app nationale. iOS et web gardent « Foursquare CI ».

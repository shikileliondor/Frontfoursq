# Foursquare CI — App Flutter V1.1 : verset, méditation, Découvrir, réseaux sociaux, notifications

Tu travailles dans `mon_app/`, l'app Flutter de Foursquare CI. Le backend Laravel et le panel d'administration de toutes les fonctionnalités ci-dessous sont **déjà faits et testés**. Ton travail : **uniquement la partie Flutter**, sans modifier inutilement le reste de l'app.

Lis ce document en entier avant de coder.

---

## 0. Règles

- Conserve l'architecture et les fonctionnalités existantes de la V1.
- **Aucun nouvel onglet** dans la navigation principale. Les nouveaux écrans sont des routes go_router poussées par-dessus le shell, comme `/directory`, `/settings` ou `/notifications`.
- Respecte l'identité visuelle actuelle (`lib/app/theme/`, `AppColors`, police Plus Jakarta Sans). Utilise **Lucide** (`lucide_icons_flutter`) pour toutes les nouvelles icônes.
- **Toutes les données viennent de l'API.** N'écris aucun texte biblique, historique, doctrinal ou institutionnel en dur. N'invente pas de placeholder de contenu.
- Chaque écran a un état de chargement (skeleton existant), un état d'erreur (message + bouton réessayer) et un état vide.
- Performance (hébergement mutualisé, environ 5000 utilisateurs) :
  - aucun appel en double ;
  - providers gardés en mémoire pendant la session ;
  - rafraîchissement au pull-to-refresh ;
  - images via `cached_network_image`.
- Le dépôt contient déjà des **modifications non commitées sans rapport** (splash, membership, pubspec…). Ne les annule pas et ne les mélange pas à ton travail.
- **Ne commite pas et ne pousse pas** sans accord. Ne pousse jamais sur `main`.

## 1. Existant à lire d'abord (et à imiter)

| Sujet | Où regarder |
| --- | --- |
| Routes | `lib/app/router.dart`, `lib/app/routes.dart` (`AppRoutes`), `lib/app/app_shell.dart` |
| Réseau | `lib/core/network/api_client.dart`, `api_config.dart` (base `https://api.studiobeyam.net/api/v1`, surchargeable par `--dart-define=API_BASE_URL=...`), `json.dart` (`readString`, `readText`…) |
| UI commune | `lib/core/presentation/` : `skeleton.dart`, `refreshable_scroll_view.dart`, `cover_image.dart`, `external_actions.dart` (url_launcher), `ui.dart` ; `lib/core/formatting/formatters.dart` |
| Feature modèle | `lib/features/news/` (data / domain / presentation), dont `news_detail_page.dart` pour l'affichage d'un contenu |
| Accueil | `lib/features/home/` (`home_repository.dart`, `domain/models/home_snapshot.dart`, `presentation/pages/home_page.dart`) |
| Notifications | `lib/features/notifications/data/notification_feed.dart` (lit `type`, `news_id`, `event_id`), `presentation/notifications_page.dart` (icône par type), et **`lib/main.dart` → `_onNotificationTap`** (switch sur `type` en minuscules : `news`, `event`, `general`…) |
| Annuaire national | `AppRoutes.directory` (`/directory`) |

État Riverpod 3, navigation go_router, client `http`. Les dossiers **`lib/features/daily_verse/` et `lib/features/discover/` existent mais sont vides** : utilise-les. Crée `lib/features/daily_meditation/` sur le même modèle.

## 2. Contrat de l'API

Toutes les routes ci-dessous sont **publiques** (visiteurs compris, sans authentification).

### Enveloppes

```json
// succès
{ "success": true, "data": { } }
// liste paginée
{ "success": true, "data": [ ], "meta": { "page": 1, "per_page": 15, "total": 42, "last_page": 3 } }
// erreur
{ "success": false, "error": { "code": "NOT_FOUND", "message": "…", "fields": { } } }
```
Paramètres de pagination : `?page=1&per_page=15`.

### Média (image)
```json
{ "id": "uuid", "original_name": "…", "url": "https://…", "mime_type": "image/jpeg", "width": 1080, "height": 1350 }
```
Utilise `url` tel quel. Selon le réglage serveur, l'adresse est de la forme `/api/v1/media/{id}/file` ou `/storage/media/...` : ne la reconstruis jamais toi-même.

### `GET /home` (déjà appelé par l'accueil) : nouveaux champs
```json
{
  "daily_verse": { "id": "uuid", "text": "…", "reference": "…", "bible_version": "…", "publication_date": "2026-11-27" },
  "daily_meditation": {
    "id": "uuid", "title": "…", "author": "…|null", "scripture_reference": "…|null",
    "publication_date": "2026-11-27", "image_media_id": "uuid|null", "image": { "…média" } ,
    "excerpt": "Texte brut, 200 caractères max…"
  },
  "social_links": { "facebook_url": "https://…|null", "tiktok_url": "https://…|null", "youtube_url": "https://…|null" }
}
```
- Chacun des trois champs peut valoir `null` (pas de verset ou de méditation aujourd'hui, lien non renseigné).
- Le verset et la méditation sont **nationaux** : identiques pour tous, ils ne dépendent jamais de `for_church_id`.
- `daily_meditation` dans `/home` **ne contient pas `content`** (seulement `excerpt`).

### Verset du jour
- `GET /verses/today` → verset du jour ou `data: null`.
- `GET /verses?page=&per_page=` → historique paginé, du plus récent au plus ancien, sans les dates futures.
- Forme d'un verset : `{ id, text, reference, bible_version, publication_date }`.

### Méditation du jour
- `GET /meditations/today` → méditation du jour **avec `content`**, ou `data: null`.
- `GET /meditations?page=&per_page=` → historique paginé **avec `excerpt`, sans `content`**.
- `GET /meditations/{id}` → détail **avec `content`**. Répond `404` si la méditation est programmée dans le futur ou n'existe pas.
- Forme : `{ id, title, author|null, scripture_reference|null, publication_date, image_media_id|null, image|null, excerpt, content? }`.
- `content` est du **HTML nettoyé** par le serveur. Balises possibles : `p, br, strong, em, u, ul, ol, li, h2, h3, h4, blockquote, a`.

### Découvrir Foursquare
- `GET /discover` → rubriques **publiées**, triées par `display_order`.
- `GET /discover/{key}` → une rubrique publiée, ou `404`.
- Clés fixes : `history`, `vision-missions`, `doctrine`, `national-office`, `organization`, `districts-churches`.
- Forme : `{ id, key, title, content (HTML|null), image_media_id, image|null, illustration_media_id, illustration|null, display_order, status }`.
- Pour `national-office` uniquement : `leaders: [{ id, name, position, photo_media_id, photo|null, display_order, is_published }]`, déjà triés.

### Notifications push (FCM) — `data` reçu par le téléphone
| `type` | Clés utiles | Destination à ouvrir |
| --- | --- | --- |
| `DAILY_VERSE` | `daily_verse_id` | Historique des versets (verset concerné en haut ou mis en avant) |
| `DAILY_MEDITATION` | `daily_meditation_id` | Détail de la méditation `GET /meditations/{id}` |
| `NEWS` | `news_id` | existant |
| `EVENT` | `event_id` | existant |
| `GENERAL` | — | existant (accueil) |

Toutes les valeurs de `data` sont des **chaînes**. Il y a aussi `notification_id`. L'historique public `GET /notifications` renvoie les mêmes clés (`type`, `daily_verse_id`, `daily_meditation_id`…).

Côté serveur :
- titre du push verset : `Verset du jour · {reference}` ; corps : le texte du verset ;
- titre du push méditation : `Méditation du jour · {title}` ; corps : le début du texte.

## 3. À implémenter

### 3.1 Verset du jour
- **Accueil** : une carte élégante en haut de l'accueil (après l'en-tête), alimentée par `daily_verse` de `/home`. Pas d'appel séparé à `/verses/today`. Elle affiche le texte entre guillemets, la référence et la version.
  - Si `daily_verse` est `null`, la carte **n'apparaît pas**.
- **Actions de la carte** :
  - **Partager** (feuille de partage système) : ajoute `share_plus`.
  - **WhatsApp** : `url_launcher` vers `https://wa.me/?text=<texte encodé>`, en réutilisant `external_actions.dart` si possible.
  - Texte partagé : `« {text} »\n— {reference} ({bible_version})`. Rien d'autre.
  - **Versets précédents** : ouvre l'historique.
- **Historique** (`/verses`) : liste paginée (scroll infini ou « Charger plus », comme l'existant), avec la date formatée en français via `formatters.dart` et un bouton de partage par verset. État vide : « Aucun verset publié pour le moment ».
- **Pas** de méditation ni de commentaire dans la carte du verset : la méditation est un bloc séparé.

### 3.2 Méditation du jour
- **Accueil** : une carte sous celle du verset, alimentée par `daily_meditation` de `/home`. Elle affiche :
  - l'image si présente ;
  - le titre ;
  - `scripture_reference · author` (seulement les valeurs non nulles) ;
  - l'extrait ;
  - un bouton « Lire la méditation ».
  - Si `null`, la carte n'apparaît pas.
- **Détail** (`/meditations/:id`) : charge `GET /meditations/{id}` et affiche l'image en tête, le titre, la date, le passage, l'auteur, puis `content` (HTML) rendu proprement.
  - **Rendu HTML** : regarde comment `news_detail_page.dart` affiche `content`. Si ce rendu ne gère que du texte brut, ajoute `flutter_widget_from_html_core` (léger) pour les balises listées en §2, et utilise-le aussi pour Découvrir. Les liens s'ouvrent dans le navigateur externe.
  - Partage : `{title}\n{scripture_reference}\n\n{excerpt}`.
  - En cas de `404` : état « Méditation introuvable » avec retour.
- **Historique** (`/meditations`) : liste paginée (extraits), et un tap ouvre le détail. Accessible depuis la carte d'accueil (« Toutes les méditations ») et depuis le détail.

### 3.3 Découvrir Foursquare
- **Accès** : une tuile ou carte « Découvrir Foursquare » sur l'accueil (icône Lucide `compass`). Ce n'est **pas** un onglet.
- **Liste** (`/discover`) : les rubriques renvoyées par l'API, avec une icône Lucide par clé. Vérifie que les noms existent dans la version installée, et prévois une icône par défaut pour une clé inconnue.

  | Clé | Icône Lucide |
  | --- | --- |
  | `history` | `history` |
  | `vision-missions` | `target` |
  | `doctrine` | `bookOpen` |
  | `national-office` | `users` |
  | `organization` | `network` |
  | `districts-churches` | `mapPin` |

- **Rubrique** (`/discover/:key`) : page simple et moderne avec l'image en tête si présente, le titre, le contenu HTML et l'illustration si présente.
  - `national-office` : liste des responsables avec photo (sinon avatar de repli : icône Lucide `user` ou initiales), nom et fonction, dans l'ordre reçu.
  - `districts-churches` : **réutilise l'annuaire existant** (`AppRoutes.directory`), sans créer de nouvelle liste. Si la rubrique a un contenu, affiche-le avec un bouton « Voir l'annuaire ».
- États : aucune rubrique publiée, erreur, rubrique sans contenu, `404`.

### 3.4 Réseaux sociaux nationaux
- Source : `social_links` de `/home`.
- Affiche un bloc « Nous suivre » en bas de la page Découvrir et dans les Paramètres (`/settings`), avec **uniquement les liens non nuls**. Si aucun lien n'est renseigné, n'affiche **pas** le bloc.
- Chaque bouton ouvre le lien en externe (`url_launcher`, `LaunchMode.externalApplication`).
- Icônes : Lucide `facebook` et `youtube`. Lucide n'a pas de logo TikTok : utilise une icône neutre (par exemple `music2`) avec le libellé « TikTok », sans ajouter d'asset de marque.

### 3.5 Notifications : liens directs
1. **`notification_feed.dart`** : lis aussi `daily_verse_id` et `daily_meditation_id`.
2. **`notifications_page.dart`** :
   - icône et couleur pour `DAILY_VERSE` (Lucide `bookOpen`) et `DAILY_MEDITATION` (Lucide `sunrise`) ;
   - un tap navigue comme le push (voir tableau §2) ;
   - pour les nouvelles icônes, préfère Lucide aux `Icons.*` Material.
3. **`main.dart` → `_onNotificationTap`** : ajoute les cas `daily_verse` et `daily_meditation`, sans casser les cas existants. Le clic doit marcher dans les trois situations :
   - app au premier plan (notification locale) ;
   - app en arrière-plan (`onMessageOpenedApp`) ;
   - app fermée (`getInitialMessage` / `_pendingNotificationData`).

### 3.6 Programmes (événements et actualités)
- Rien à créer : les nouveaux programmes (Autel des Parfums, Rentrée de la Côtière, annonces « Bientôt »…) arrivent par les listes existantes `/events` et `/news`.
- **Correction d'affichage** : quand l'heure d'un événement n'est pas connue, le serveur enregistre la journée entière, de `00:00:00` à `23:59:59` le même jour. Dans ce cas, n'affiche pas « 00h00 – 23h59 » mais seulement la date (ou « Horaire non précisé »). Fais-le dans les cartes et dans le détail d'événement.

## 4. Routes à ajouter (dans `AppRoutes` + `router.dart`)

`/verses`, `/meditations`, `/meditations/:id`, `/discover`, `/discover/:key`. Elles sont poussées hors du shell, comme `/directory`.

## 5. Tests et vérification

- **Tests unitaires de parsing**, champs `null` compris :
  - verset ;
  - méditation (avec et sans `content`) ;
  - rubrique ;
  - responsable ;
  - `social_links` ;
  - les nouveaux champs de `home_snapshot` ;
  - les types `DAILY_VERSE` et `DAILY_MEDITATION` dans `notification_feed`.
- **Tests widget** :
  - carte verset présente ou absente ;
  - carte méditation présente ou absente ;
  - détail méditation en `404` ;
  - liste Découvrir vide, en erreur et remplie ;
  - page `national-office` avec et sans photo ;
  - bloc « Nous suivre » masqué quand tous les liens sont `null` ;
  - événement « journée entière » sans heure.
- **Navigation des notifications** : un test qui vérifie que `daily_meditation` + `daily_meditation_id` ouvre `/meditations/{id}`.
- **Commandes** : `flutter analyze` sans nouvel avertissement, `flutter test` entièrement vert. Les tests existants doivent continuer à passer.
- **Essai sur téléphone** contre l'API locale si la production n'a pas encore ces routes : `adb reverse tcp:8000 tcp:8000` puis `flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1`.

## 6. Rapport final attendu

- Fichiers créés et modifiés.
- Dépendances ajoutées (`share_plus`, éventuellement `flutter_widget_from_html_core`).
- Résultats de `flutter analyze` et `flutter test`.
- Ce qui reste à vérifier à la main sur le téléphone (notamment les trois scénarios de clic sur notification).

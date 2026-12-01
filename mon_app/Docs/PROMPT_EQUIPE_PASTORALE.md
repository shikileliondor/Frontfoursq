# Foursquare CI — Équipe pastorale et lien de don de l'église

Deux ajouts à la fiche d'une église, gérés dans l'admin et affichés dans l'onglet **Mon église** de
l'app (édition REVAPP en priorité, mais rien de spécifique à REVAPP dans le code).

1. **Équipe pastorale** : les responsables de l'église (photo, nom, fonction), dans un ordre choisi.
2. **Lien de don** : un lien de paiement externe (ex. Wave
   `https://pay.wave.com/m/M_ci_XF7Fts2YKKpD/c/ci/` pour Niangon Révélation), saisi dans l'admin,
   jamais écrit en dur dans l'app.

## 0. Règles

- **Lis l'existant et imite-le.** Le modèle à copier est `NationalLeader` (bureau national de
  Découvrir) : modèle, migration, `NationalLeaderController` admin, `NationalLeaderResource`, page
  admin, et dans Flutter `discover.dart` (`Leader`, `leaderFromJson`) et `LeaderRow`.
- Toutes les données viennent de l'API. Aucun nom, photo ou lien en dur.
- Ne modifie que ce qui est lié. Ne commite pas et ne pousse pas sans accord.
- Le dépôt backend a déjà des modifications non commitées : ne les mélange pas à ton travail.

## 1. Backend (Laravel — `C:\xampp\htdocs\four\laravel-foursquare\project`)

### Données
- Table `church_leaders` (UUID) : `church_id` (FK `churches`, cascade), `name`, `position` nullable,
  `photo_media_id` nullable (FK `media`), `display_order` (défaut 0), `is_published` (défaut false),
  timestamps.
- Modèle `ChurchLeader` : comme `NationalLeader` (`HasUuids`, `RefreshesPublicCache`, relation
  `photo`) + relation `church`. `Church::leaders()` en `hasMany`, triée par `display_order`.
- Colonne `churches.donation_url` (string nullable).
  - Validation : URL `https` uniquement, hôte dans une liste autorisée en config
    (`config('app.donation_hosts')`, par défaut `pay.wave.com`). Toute autre adresse : `422`.

### Admin (authentifié)
- CRUD `Route::apiResource('churches.leaders', Admin\ChurchLeaderController::class)` (imbriqué),
  ou `church-leaders` avec `church_id`, au choix, mais cohérent avec le reste.
- Périmètre : un admin ne gère que les églises qu'il peut gérer (`Church::manageableBy`), comme
  `Admin\ChurchController`.
- `donation_url` modifiable dans le formulaire d'édition d'église existant.
- Panel admin : dans la fiche église, une section « Équipe pastorale » (liste ordonnable, ajout,
  édition, publication, photo via le sélecteur de média existant) et un champ « Lien de don ».

### API publique
- `GET /churches/{id}` (et la liste, si peu coûteux) renvoie :
  ```json
  {
    "donation_url": "https://pay.wav e.com/...|null",
    "leaders": [
      { "id": "uuid", "name": "…", "position": "…|null", "photo": { "url": "…" } | null, "display_order": 0 }
    ]
  }
  ```
  `leaders` ne contient que les responsables **publiés**, déjà triés. Charger `leaders.photo` en
  eager loading (pas de N+1).
- Le cache public doit être invalidé quand un responsable ou le lien change.

### Tests (Pest/PHPUnit, comme `tests/Feature`)
- Seuls les responsables publiés apparaissent, dans l'ordre.
- `donation_url` refusé s'il n'est pas `https` ou pas d'un hôte autorisé.
- Un admin d'une autre église ne peut pas gérer ces responsables.

## 2. Flutter (`mon_app/`)

### Données
- `Church` (`features/churches/domain/models/church.dart`) : ajoute `donationUrl` et
  `leaders` (`List<Leader>`). Réutilise `Leader` / `leaderFromJson` de `features/discover/discover.dart`
  (déplace-les dans `core/` seulement si l'import croisé devient gênant).
- Parse dans `churchFromJson` : `readString(json, ['donation_url'])`,
  `readList(json, 'leaders').map(leaderFromJson).nonNulls`.

### Onglet « Mon église »
- **Équipe pastorale** : section `SectionHeader('Équipe pastorale')` + carte avec `LeaderRow`
  (photo ou avatar de repli, nom, fonction), dans l'ordre reçu. Masquée si la liste est vide.
  Place-la après les infos pratiques, avant les actualités.
- **Faire un don** : bouton bien visible (`FilledButton.icon`, icône Lucide `heartHandshake` ou
  `handCoins` — vérifie le nom dans la version installée). Il ouvre `donationUrl` en externe
  (`ExternalActions.web`, `LaunchMode.externalApplication`). Masqué si `donationUrl` est `null`.
  Petit texte sous le bouton : « Le paiement se fait dans Wave. »
- La fiche église de l'annuaire (`ChurchDetailPage`) affiche aussi l'équipe et le bouton.

### Tests
- Parsing : église avec et sans `leaders` / `donation_url` (champs `null` compris).
- Widget : section équipe masquée si vide ; bouton don absent si `donationUrl` est `null`,
  présent sinon.
- `flutter analyze` sans problème, `flutter test` entièrement vert.

## 3. Rapport attendu
Fichiers créés et modifiés (back et front), migration à lancer en production
(`php artisan migrate --force`), résultats des tests, et ce qu'il reste à saisir dans l'admin
(équipe de Niangon Révélation, lien Wave).

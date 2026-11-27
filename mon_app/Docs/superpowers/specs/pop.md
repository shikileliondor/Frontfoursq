Analyse l’application Flutter Foursquare CI existante et implémente uniquement les deux fonctionnalités ci-dessous. Le backend Laravel et le panel d’administration sont déjà terminés.

1. Verset du jour

- Afficher le verset du jour sur l’accueil dans une carte moderne respectant l’identité visuelle existante.
- Afficher le texte, la référence et la version biblique.
- Ajouter un bouton de partage utilisant le système de partage natif, compatible notamment avec WhatsApp.
- Ajouter une page d’historique paginée des versets précédents.
- Gérer les notifications de type `DAILY_VERSE` et ouvrir le verset concerné lorsqu’elles sont sélectionnées.
- Le verset est national : ne jamais le filtrer par district ou église.

API :
- `GET /api/v1/home` → champ `data.daily_verse`
- `GET /api/v1/verses/today`
- `GET /api/v1/verses?page=1`

Champs d’un verset :
- `id`
- `text`
- `reference`
- `bible_version`
- `publication_date`

2. Découvrir Foursquare

- Ajouter un accès « Découvrir Foursquare » depuis la page d’accueil.
- Ne pas ajouter d’onglet dans la navigation principale.
- Créer une page présentant les six rubriques avec Lucide Icons :
  - `history` : Notre histoire
  - `vision-missions` : Notre vision et nos missions
  - `doctrine` : Notre doctrine
  - `national-office` : Le bureau national
  - `organization` : Notre organisation
  - `districts-churches` : Nos districts et églises
- Créer une page de détail moderne pour afficher textes, images et illustrations.
- Pour `national-office`, afficher les responsables publiés selon leur ordre : photo, nom et fonction.
- Pour `districts-churches`, réutiliser l’annuaire national déjà présent dans l’application. Ne pas recréer un second annuaire.
- Cet espace doit être accessible aux visiteurs non connectés.

API :
- `GET /api/v1/discover`
- `GET /api/v1/discover/{key}`

Contraintes obligatoires

- Respecter l’architecture, le state management, le routeur, le client HTTP, le cache, les composants et le design system déjà utilisés.
- Utiliser Lucide Icons.
- Ne modifier ni le backend Laravel ni le panel admin.
- Ne pas inventer de textes bibliques, historiques, doctrinaux ou institutionnels.
- Ne pas ajouter de méditation ni de commentaire biblique.
- Ne pas ajouter de nouvel onglet principal.
- Prévoir les états chargement, erreur, contenu vide et nouvelle tentative.
- Réutiliser le système existant de notifications, de médias et de cache.
- Ne pas casser les fonctionnalités V1.
- Ajouter les tests unitaires/widgets nécessaires.
- Exécuter `flutter analyze` et les tests avant de terminer.
- Ne pas pousser sur `main`.

Commence par analyser le projet et les conventions existantes, puis implémente directement les fonctionnalités avec le minimum de modifications hors périmètre.
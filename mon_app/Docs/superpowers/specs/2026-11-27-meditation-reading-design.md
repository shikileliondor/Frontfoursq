# Mise en forme de lecture des méditations

## Intention

Rendre le texte complet d'une méditation agréable à lire sur téléphone, sans modifier son contenu ni alourdir visuellement la page.

## Résultat attendu

- Paragraphes plus lisibles et correctement espacés.
- Titres et sous-titres clairement hiérarchisés.
- Listes aérées avec retraits réguliers.
- Citations visuellement distinguées par une bordure et un fond discret.
- Liens identifiables et toujours ouvrables.
- Mise en valeur cohérente du gras et de l'italique.

## Hors périmètre

- Modification du texte envoyé par l'API.
- Éditeur de méditation dans l'application.
- Nouveau thème ou changement général de la typographie de l'application.

## Approches considérées

1. Modifier le rendu HTML global : plus rapide, mais risque de changer les autres pages utilisant ce composant.
2. Ajouter un mode `reading` au composant HTML : retenu, car il permet une mise en forme dédiée aux méditations tout en préservant les autres écrans.

## Validation

Un test de widget vérifiera la présence du mode de lecture et ses styles principaux avant l'implémentation. L'analyse Flutter et la suite de tests complète seront ensuite exécutées.

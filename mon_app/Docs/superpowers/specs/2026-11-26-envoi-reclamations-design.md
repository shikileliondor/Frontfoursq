# Envoi automatique des réclamations

## Intention

Toutes les réclamations et demandes relatives aux données doivent être transmises automatiquement à `noreply@studiobeyam.net`, sans demander à l'utilisateur d'ouvrir son application de messagerie.

## Conception retenue

- Le formulaire Flutter conserve l'envoi HTTPS vers `POST /api/v1/privacy/data-requests`.
- La version Android de production reçoit la permission Internet actuellement absente de son manifeste principal.
- Le serveur reste responsable de l'enregistrement de la demande, de la création de la référence `DCP-...` et de l'envoi de l'e-mail à `noreply@studiobeyam.net`.
- Aucun identifiant ni mot de passe de messagerie n'est intégré dans l'application mobile.
- Le message d'erreur affiché doit rester explicite en cas d'échec réseau ou serveur.

## Approches considérées

1. **API puis e-mail côté serveur — retenue.** Envoi réellement automatique, sécurisé et traçable.
2. **Lien `mailto:`.** Plus simple, mais l'utilisateur doit confirmer manuellement l'envoi et une application e-mail doit être installée.
3. **SMTP directement dans l'application.** Rejeté, car les identifiants seraient récupérables dans l'APK et pourraient être détournés.

## Limites et dépendance serveur

Ce dépôt contient uniquement l'application Flutter. La correction Android peut être réalisée ici. La destination effective de l'e-mail doit aussi être configurée dans le dépôt du serveur Laravel ; sans accès à ce serveur, l'application peut garantir la transmission à l'API, mais pas l'acheminement final du courriel.

## Vérification

- Construire l'APK release et confirmer la présence de `android.permission.INTERNET` dans le manifeste fusionné.
- Tester la soumission du formulaire avec une réponse API simulée et vérifier l'affichage de la référence.
- Sur le serveur, tester qu'une demande valide déclenche un message destiné à `noreply@studiobeyam.net`.

import 'package:flutter/material.dart';

import '../../../core/network/api_config.dart';
import '../../../core/presentation/external_actions.dart';
import '../../../core/constants/app_icons.dart';

/// Ouvre une page juridique publiee par le serveur, hors de l'app.
Future<void> openLegalPage(BuildContext context, LegalPage page) =>
    openExternal(context, () => ExternalActions.web(page.url));

/// Lien « Politique de confidentialite » sous un texte de consentement.
class PrivacyPolicyLink extends StatelessWidget {
  const PrivacyPolicyLink({super.key});

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      onPressed: () => openLegalPage(context, LegalPage.privacy),
      icon: const Icon(AppIcons.link, size: 16),
      label: const Text('Lire la Politique de confidentialité'),
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
      ),
    ),
  );
}

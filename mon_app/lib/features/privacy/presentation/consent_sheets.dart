import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/presentation/ui.dart';
import '../data/privacy_repository.dart';
import 'legal_links.dart';

/// Mention legale sous le choix de l'eglise (LEGAL_PUBLIC_APP.md, section 5).
/// `true` : confirmer, `false` : continuer sans choisir, `null` : fermee.
Future<bool?> showChurchConsentSheet(BuildContext context, String churchName) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _ConsentSheet(
      icon: AppIcons.church,
      title: churchName,
      message:
          "Le choix d'une église est facultatif. Il sert à personnaliser les "
          'contenus et notifications reçus et peut révéler une opinion ou une '
          'activité religieuse. En sélectionnant « Confirmer », vous consentez '
          "spécifiquement à l'enregistrement de ce choix et à son association "
          'avec votre appareil. Vous pourrez le modifier ou le supprimer à tout '
          'moment. Consultez la Politique de confidentialité.',
      confirmLabel: 'Confirmer mon choix',
      declineLabel: 'Continuer sans choisir',
      showPolicyLink: true,
    ),
  );
}

/// Pose une seule fois la question des notifications, avant la demande
/// du systeme.
Future<void> maybeAskPushConsent(BuildContext context, WidgetRef ref) async {
  if (kIsWeb || ref.read(pushConsentProvider) != null) return;
  final accepted = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    builder: (context) => const _ConsentSheet(
      icon: AppIcons.bell,
      title: 'Recevoir les notifications ?',
      message:
          'Souhaitez-vous recevoir les informations nationales et, si vous '
          'choisissez une église, celles de son district et de cette église ? '
          'Un identifiant technique du téléphone sera transmis à Firebase pour '
          'acheminer les notifications. Vous pourrez désactiver cette fonction '
          'à tout moment.',
      confirmLabel: 'Activer les notifications',
      declineLabel: 'Plus tard',
    ),
  );

  await setPushNotifications(ref, accepted ?? false);
}

/// Active (apres l'autorisation du systeme) ou coupe les notifications.
Future<void> setPushNotifications(WidgetRef ref, bool enable) async {
  var granted = false;
  if (enable) {
    final settings = await FirebaseMessaging.instance.requestPermission();
    granted =
        settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }
  await ref.read(privacyRepositoryProvider).setPushNotifications(granted);
}

class _ConsentSheet extends StatelessWidget {
  const _ConsentSheet({
    required this.icon,
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.declineLabel,
    this.showPolicyLink = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String confirmLabel;
  final String declineLabel;
  final bool showPolicyLink;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: SoftIcon(icon, size: 56)),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.body,
                height: 1.5,
              ),
            ),
            if (showPolicyLink) const PrivacyPolicyLink(),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(confirmLabel),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              style: TextButton.styleFrom(foregroundColor: AppColors.muted),
              child: Text(declineLabel),
            ),
          ],
        ),
      ),
    );
  }
}

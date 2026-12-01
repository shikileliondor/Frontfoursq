import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/theme/app_colors.dart';
import '../formatting/formatters.dart';
import '../network/offline_status.dart';

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({required this.status, super.key});

  final OfflineStatus status;

  @override
  Widget build(BuildContext context) {
    if (!status.isOffline) return const SizedBox.shrink();
    final cachedAt = status.cachedAt?.toLocal();
    final detail = cachedAt == null
        ? 'Contenu enregistré sur cet appareil'
        : 'Contenu enregistré ${FrenchDates.ago(cachedAt)}';

    return Material(
      color: AppColors.goldSoft,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Row(
            children: [
              const Icon(
                LucideIcons.wifiOff,
                size: 16,
                color: AppColors.goldDark,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Mode hors ligne · $detail',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.goldDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../constants/app_icons.dart';
import '../network/api_client.dart';
import '../domain/scope.dart';
import '../formatting/formatters.dart';
import 'social_icons.dart';

/// Carte blanche aux coins arrondis et a l'ombre douce.
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.onTap,
    this.padding = EdgeInsets.zero,
    this.radius = AppRadius.lg,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: AppShadows.soft,
      ),
      child: Material(
        color: AppColors.surface,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Intercale un trait fin entre les lignes d'une liste dans une carte.
List<Widget> withDividers(Iterable<Widget> rows, {double indent = 16}) {
  final result = <Widget>[];
  for (final row in rows) {
    if (result.isNotEmpty) result.add(Divider(indent: indent, endIndent: 16));
    result.add(row);
  }
  return result;
}

class Pill extends StatelessWidget {
  const Pill({
    required this.label,
    this.color = AppColors.muted,
    this.background = AppColors.surfaceMuted,
    this.icon,
    super.key,
  });

  final String label;
  final Color color;
  final Color background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ScopePill extends StatelessWidget {
  const ScopePill(this.scope, {super.key});

  final Scope? scope;

  @override
  Widget build(BuildContext context) {
    final scope = this.scope;
    if (scope == null) return const SizedBox.shrink();
    return Pill(
      label: scope.label,
      color: AppColors.scope(scope),
      background: AppColors.scopeSoft(scope),
    );
  }
}

/// Titre d'onglet : une ligne simple, alignee avec la cloche a droite.
class PageHeader extends StatelessWidget {
  const PageHeader({required this.title, this.trailing, super.key});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    this.actionLabel = 'Tout voir',
    this.onAction,
    super.key,
  });

  final String title;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ),
          if (onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(actionLabel, style: const TextStyle(fontSize: 13.5)),
            ),
        ],
      ),
    );
  }
}

class SoftIcon extends StatelessWidget {
  const SoftIcon(
    IconData this.icon, {
    this.color = AppColors.red,
    this.background = AppColors.redSoft,
    this.size = 44,
    super.key,
  }) : brand = null;

  /// Logo de marque (WhatsApp, Facebook…) au lieu d'une icone Lucide.
  const SoftIcon.brand(
    FaIconData this.brand, {
    this.color = AppColors.red,
    this.background = AppColors.redSoft,
    this.size = 44,
    super.key,
  }) : icon = null;

  final IconData? icon;
  final FaIconData? brand;
  final Color color;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) {
    final glyphSize = size * 0.48;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: brand != null
          ? Center(child: FaIcon(brand, color: color, size: glyphSize))
          : Icon(icon, color: color, size: glyphSize),
    );
  }
}

/// Bloc date « 12 / AOÛT » des evenements.
class DateBadge extends StatelessWidget {
  const DateBadge(this.date, {this.size = 56, super.key});

  final DateTime? date;
  final double size;

  @override
  Widget build(BuildContext context) {
    final date = this.date;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.redSoft,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: date == null
          ? const Icon(AppIcons.events, color: AppColors.red)
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  FrenchDates.day(date),
                  style: TextStyle(
                    fontSize: size * 0.36,
                    fontWeight: FontWeight.w800,
                    color: AppColors.red,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  FrenchDates.monthAbbr(date),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.redDark,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
    );
  }
}

class IconLine extends StatelessWidget {
  const IconLine(this.icon, this.text, {this.maxLines = 1, super.key});

  final IconData icon;
  final String text;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 15, color: AppColors.subtle),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.muted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

/// Bouton rond facon « action rapide » : Appeler, WhatsApp, Itineraire…
class QuickAction extends StatelessWidget {
  const QuickAction({
    required IconData this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.red,
    super.key,
  }) : network = null;

  /// Action vers un reseau (WhatsApp…) : son logo et sa couleur officiels.
  QuickAction.network(
    SocialNetwork this.network, {
    required this.label,
    required this.onTap,
    super.key,
  }) : icon = null,
       color = network.color;

  final IconData? icon;
  final SocialNetwork? network;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final background = color.withValues(alpha: 0.1);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (network case final network?)
              SoftIcon.brand(
                network.icon,
                color: color,
                background: background,
                size: 54,
              )
            else
              SoftIcon(icon!, color: color, background: background, size: 54),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class InfoRow extends StatelessWidget {
  const InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            SoftIcon(
              icon,
              color: AppColors.navy,
              background: AppColors.surfaceMuted,
              size: 40,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.subtle,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              const Icon(AppIcons.chevronRight, color: AppColors.subtle),
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    this.message,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SoftIcon(
              icon,
              color: AppColors.muted,
              background: AppColors.surfaceMuted,
              size: 68,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.muted,
                  height: 1.45,
                ),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({required this.onRetry, this.error, super.key});

  final VoidCallback onRetry;
  final Object? error;

  @override
  Widget build(BuildContext context) {
    final apiError = error is ApiException ? error! as ApiException : null;
    return EmptyState(
      icon: apiError?.kind == ApiFailureKind.server
          ? AppIcons.error
          : AppIcons.offline,
      title: apiError?.userTitle ?? 'Connexion impossible',
      message:
          apiError?.userMessage ??
          'Vérifiez votre connexion internet puis réessayez.',
      action: FilledButton.icon(
        onPressed: onRetry,
        icon: const Icon(AppIcons.retry, size: 20),
        label: const Text('Réessayer'),
      ),
    );
  }
}

class LoadingState extends StatelessWidget {
  const LoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(48),
        child: SizedBox.square(
          dimension: 28,
          child: CircularProgressIndicator(strokeWidth: 2.6),
        ),
      ),
    );
  }
}

/// Barre du haut des pages detail : un simple bouton retour rond.
class DetailTopBar extends StatelessWidget {
  const DetailTopBar({this.title, super.key});

  final String? title;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: AppShadows.soft,
              ),
              child: Material(
                color: AppColors.surface,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Retour',
                  icon: const Icon(AppIcons.back),
                  color: AppColors.ink,
                  onPressed: () {
                    // Ouvert depuis une notification, il n'y a rien a depiler.
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/home');
                    }
                  },
                ),
              ),
            ),
            if (title != null) ...[
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

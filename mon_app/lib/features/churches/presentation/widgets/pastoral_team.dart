import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/presentation/ui.dart';
import '../../../discover/discover.dart';

/// Equipe pastorale : rangee de cartes a faire defiler, dans l'ordre recu.
class PastoralTeam extends StatelessWidget {
  const PastoralTeam({required this.leaders, super.key});

  final List<Leader> leaders;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 214,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(vertical: 4),
        itemCount: leaders.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) => _LeaderCard(leader: leaders[index]),
      ),
    );
  }
}

class _LeaderCard extends StatelessWidget {
  const _LeaderCard({required this.leader});

  final Leader leader;

  @override
  Widget build(BuildContext context) {
    final description = leader.description;
    return SizedBox(
      width: 148,
      child: AppCard(
        onTap: description == null ? null : () => _showDetails(context),
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        child: Column(
          children: [
            _Avatar(photoUrl: leader.photoUrl, radius: 42),
            const SizedBox(height: 12),
            Text(
              leader.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
            ),
            if (leader.position != null) ...[
              const SizedBox(height: 4),
              Text(
                leader.position!,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.muted,
                  height: 1.3,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showDetails(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            children: [
              _Avatar(photoUrl: leader.photoUrl, radius: 52),
              const SizedBox(height: 14),
              Text(
                leader.name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (leader.position != null) ...[
                const SizedBox(height: 4),
                Text(
                  leader.position!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
              const SizedBox(height: 16),
              Text(
                leader.description!,
                textAlign: TextAlign.justify,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.body,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ligne « Pasteur » de la fiche : photo ronde a la place de l'icone.
/// Toucher la photo l'affiche en grand.
class PastorRow extends StatelessWidget {
  const PastorRow({
    required this.label,
    required this.name,
    this.photoUrl,
    this.thumbUrl,
    super.key,
  });

  final String label;
  final String name;

  /// Photo en grand (au toucher) ; [thumbUrl] sert pour la pastille.
  final String? photoUrl;
  final String? thumbUrl;

  @override
  Widget build(BuildContext context) {
    final photo = photoUrl;
    return InkWell(
      onTap: photo == null ? null : () => _showPhoto(context, photo),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // Meme taille que les icones des autres lignes (40 px).
            _Avatar(photoUrl: thumbUrl ?? photo, radius: 20),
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
                    name,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPhoto(BuildContext context, String photo) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Image(
                image: CachedNetworkImageProvider(photo),
                fit: BoxFit.cover,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                '$label · $name',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.photoUrl, required this.radius});

  final String? photoUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final photo = photoUrl;
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.surfaceMuted,
      foregroundImage: photo == null ? null : CachedNetworkImageProvider(photo),
      child: Icon(LucideIcons.user, color: AppColors.muted, size: radius * 0.8),
    );
  }
}

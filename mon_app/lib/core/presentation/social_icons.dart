import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../app/theme/app_colors.dart';

/// Reseaux sociaux et messageries : logo officiel et couleur de marque.
///
/// Le nom de chaque valeur reprend la cle de l'API (`facebook_url`,
/// `social.tiktok`…), ce qui permet `SocialNetwork.values.asNameMap()[cle]`.
enum SocialNetwork {
  whatsapp('WhatsApp', FontAwesomeIcons.whatsapp, Color(0xFF25D366)),
  facebook('Facebook', FontAwesomeIcons.facebookF, Color(0xFF1877F2)),
  instagram('Instagram', FontAwesomeIcons.instagram, Color(0xFFE1306C)),
  tiktok('TikTok', FontAwesomeIcons.tiktok, Color(0xFF111111)),
  youtube('YouTube', FontAwesomeIcons.youtube, Color(0xFFFF0000)),
  website('Site web', FontAwesomeIcons.globe, AppColors.navy);

  const SocialNetwork(this.label, this.icon, this.color);

  final String label;
  final FaIconData icon;
  final Color color;

  /// Degrade officiel d'Instagram ; couleur unie pour les autres.
  Gradient? get gradient => this == instagram
      ? const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            Color(0xFFFEDA75),
            Color(0xFFFA7E1E),
            Color(0xFFD62976),
            Color(0xFF962FBF),
            Color(0xFF4F5BD5),
          ],
        )
      : null;
}

/// Pastille ronde aux couleurs du reseau, sans texte : le logo suffit.
/// Le nom du reseau reste lu par les lecteurs d'ecran et en infobulle.
class SocialIconButton extends StatelessWidget {
  const SocialIconButton({
    required this.network,
    required this.onTap,
    this.size = 52,
    super.key,
  });

  final SocialNetwork network;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: network.label,
      child: Semantics(
        button: true,
        label: network.label,
        excludeSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: network.gradient == null ? network.color : null,
              gradient: network.gradient,
            ),
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: Center(
                child: FaIcon(
                  network.icon,
                  color: Colors.white,
                  size: size * 0.46,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rangee de logos : un par lien renseigne, dans l'ordre de [links].
class SocialLinksBar extends StatelessWidget {
  const SocialLinksBar({required this.links, required this.onOpen, super.key});

  final Map<SocialNetwork, String> links;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 18,
      runSpacing: 12,
      children: [
        for (final MapEntry(key: network, value: url) in links.entries)
          SocialIconButton(
            key: Key('social-${network.name}'),
            network: network,
            onTap: () => onOpen(url),
          ),
      ],
    );
  }
}

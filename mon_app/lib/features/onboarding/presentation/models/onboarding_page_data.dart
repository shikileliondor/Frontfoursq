import '../../../../core/constants/app_assets.dart';

final class OnboardingPageData {
  const OnboardingPageData({
    required this.title,
    required this.description,
    required this.imagePath,
  });

  final String title;
  final String description;
  final String imagePath;
}

const onboardingPages = [
  OnboardingPageData(
    title: "Bienvenue chez Foursquare Côte d'Ivoire",
    description:
        "Retrouve toute la vie de l'Église, les nouvelles et les grands rendez-vous au même endroit.",
    imagePath: AppAssets.community,
  ),
  OnboardingPageData(
    title: 'Ne manque aucun temps fort',
    description:
        'Reçois les annonces officielles et découvre les événements qui font vivre notre communauté.',
    imagePath: AppAssets.welcome,
  ),
  OnboardingPageData(
    title: 'Ton église, toujours proche',
    description:
        'Choisis ton assemblée pour retrouver ses contacts, ses horaires et les informations qui te concernent.',
    imagePath: AppAssets.events,
  ),
];

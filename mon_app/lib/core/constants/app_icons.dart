import 'package:flutter/widgets.dart';

/// Iconographie unique de l'application : Phosphor (phosphoricons.com).
///
/// Un seul dessin partout : trait « Regular », et version pleine (« Fill »)
/// pour l'onglet actif et les etats actives (favori). Les ecrans passent par
/// ces noms, jamais par une autre librairie d'icones.
abstract final class AppIcons {
  // Polices fournies par le paquet phosphor_flutter. Son code Dart n'est pas
  // importe : il etend IconData, que Flutter interdit desormais.
  static const _package = 'phosphor_flutter';
  static const _regular = 'PhosphorRegular';
  static const _fill = 'PhosphorFill';

  // Onglets : contour, et plein quand l'onglet est ouvert.
  static const IconData home = IconData(
    0xe2c2,
    fontFamily: _regular,
    fontPackage: _package,
  ); // house
  static const IconData homeActive = IconData(
    0xe2c2,
    fontFamily: _fill,
    fontPackage: _package,
  ); // house
  static const IconData news = IconData(
    0xe344,
    fontFamily: _regular,
    fontPackage: _package,
  ); // newspaper
  static const IconData newsActive = IconData(
    0xe344,
    fontFamily: _fill,
    fontPackage: _package,
  ); // newspaper
  static const IconData events = IconData(
    0xe7b4,
    fontFamily: _regular,
    fontPackage: _package,
  ); // calendarDots
  static const IconData eventsActive = IconData(
    0xe7b4,
    fontFamily: _fill,
    fontPackage: _package,
  ); // calendarDots
  static const IconData church = IconData(
    0xecea,
    fontFamily: _regular,
    fontPackage: _package,
  ); // church
  static const IconData churchActive = IconData(
    0xecea,
    fontFamily: _fill,
    fontPackage: _package,
  ); // church

  // Contenus
  static const IconData calendar = IconData(
    0xe108,
    fontFamily: _regular,
    fontPackage: _package,
  ); // calendar
  static const IconData bible = IconData(
    0xe8f2,
    fontFamily: _regular,
    fontPackage: _package,
  ); // bookOpenText
  static const IconData meditation = IconData(
    0xe5b6,
    fontFamily: _regular,
    fontPackage: _package,
  ); // sunHorizon
  static const IconData courses = IconData(
    0xe62c,
    fontFamily: _regular,
    fontPackage: _package,
  ); // graduationCap
  static const IconData polls = IconData(
    0xe152,
    fontFamily: _regular,
    fontPackage: _package,
  ); // chartBarHorizontal
  static const IconData announcement = IconData(
    0xe324,
    fontFamily: _regular,
    fontPackage: _package,
  ); // megaphone
  static const IconData sparkle = IconData(
    0xe6a2,
    fontFamily: _regular,
    fontPackage: _package,
  ); // sparkle
  static const IconData discover = IconData(
    0xe1c8,
    fontFamily: _regular,
    fontPackage: _package,
  ); // compass
  static const IconData history = IconData(
    0xe1a0,
    fontFamily: _regular,
    fontPackage: _package,
  ); // clockCounterClockwise
  static const IconData target = IconData(
    0xe47c,
    fontFamily: _regular,
    fontPackage: _package,
  ); // target
  static const IconData organization = IconData(
    0xe67c,
    fontFamily: _regular,
    fontPackage: _package,
  ); // treeStructure
  static const IconData document = IconData(
    0xe23a,
    fontFamily: _regular,
    fontPackage: _package,
  ); // fileText
  static const IconData pdf = IconData(
    0xe702,
    fontFamily: _regular,
    fontPackage: _package,
  ); // filePdf
  static const IconData image = IconData(
    0xe2ca,
    fontFamily: _regular,
    fontPackage: _package,
  ); // image
  static const IconData donate = IconData(
    0xe810,
    fontFamily: _regular,
    fontPackage: _package,
  ); // handHeart

  // Favoris : coeur vide, plein une fois ajoute.
  static const IconData favorite = IconData(
    0xe2a8,
    fontFamily: _regular,
    fontPackage: _package,
  ); // heart
  static const IconData favoriteOn = IconData(
    0xe2a8,
    fontFamily: _fill,
    fontPackage: _package,
  ); // heart

  // Personnes
  static const IconData person = IconData(
    0xe4c2,
    fontFamily: _regular,
    fontPackage: _package,
  ); // user
  static const IconData users = IconData(
    0xe4d6,
    fontFamily: _regular,
    fontPackage: _package,
  ); // users
  static const IconData account = IconData(
    0xe4cc,
    fontFamily: _regular,
    fontPackage: _package,
  ); // userGear

  // Coordonnees et lieux
  static const IconData location = IconData(
    0xe316,
    fontFamily: _regular,
    fontPackage: _package,
  ); // mapPin
  static const IconData directions = IconData(
    0xeade,
    fontFamily: _regular,
    fontPackage: _package,
  ); // navigationArrow
  static const IconData phone = IconData(
    0xe3b8,
    fontFamily: _regular,
    fontPackage: _package,
  ); // phone
  static const IconData message = IconData(
    0xe168,
    fontFamily: _regular,
    fontPackage: _package,
  ); // chatCircle
  static const IconData mail = IconData(
    0xe218,
    fontFamily: _regular,
    fontPackage: _package,
  ); // envelopeSimple
  static const IconData clock = IconData(
    0xe19a,
    fontFamily: _regular,
    fontPackage: _package,
  ); // clock

  // Notifications
  static const IconData bell = IconData(
    0xe0ce,
    fontFamily: _regular,
    fontPackage: _package,
  ); // bell
  static const IconData bellOn = IconData(
    0xe5e8,
    fontFamily: _regular,
    fontPackage: _package,
  ); // bellRinging
  static const IconData bellOff = IconData(
    0xe0d4,
    fontFamily: _regular,
    fontPackage: _package,
  ); // bellSlash

  // Navigation et actions
  static const IconData back = IconData(
    0xe058,
    fontFamily: _regular,
    fontPackage: _package,
  ); // arrowLeft
  static const IconData forward = IconData(
    0xe06c,
    fontFamily: _regular,
    fontPackage: _package,
  ); // arrowRight
  static const IconData chevronLeft = IconData(
    0xe138,
    fontFamily: _regular,
    fontPackage: _package,
  ); // caretLeft
  static const IconData chevronRight = IconData(
    0xe13a,
    fontFamily: _regular,
    fontPackage: _package,
  ); // caretRight
  static const IconData close = IconData(
    0xe4f6,
    fontFamily: _regular,
    fontPackage: _package,
  ); // x
  static const IconData search = IconData(
    0xe30c,
    fontFamily: _regular,
    fontPackage: _package,
  ); // magnifyingGlass
  static const IconData share = IconData(
    0xe408,
    fontFamily: _regular,
    fontPackage: _package,
  ); // shareNetwork
  static const IconData link = IconData(
    0xe5de,
    fontFamily: _regular,
    fontPackage: _package,
  ); // arrowSquareOut
  static const IconData retry = IconData(
    0xe036,
    fontFamily: _regular,
    fontPackage: _package,
  ); // arrowClockwise
  static const IconData change = IconData(
    0xe0a0,
    fontFamily: _regular,
    fontPackage: _package,
  ); // arrowsLeftRight
  static const IconData settings = IconData(
    0xe270,
    fontFamily: _regular,
    fontPackage: _package,
  ); // gear

  // Etats
  static const IconData check = IconData(
    0xe184,
    fontFamily: _regular,
    fontPackage: _package,
  ); // checkCircle
  static const IconData info = IconData(
    0xe2ce,
    fontFamily: _regular,
    fontPackage: _package,
  ); // info
  static const IconData alert = IconData(
    0xe4e2,
    fontFamily: _regular,
    fontPackage: _package,
  ); // warningCircle
  static const IconData error = IconData(
    0xe4e0,
    fontFamily: _regular,
    fontPackage: _package,
  ); // warning
  static const IconData empty = IconData(
    0xe4aa,
    fontFamily: _regular,
    fontPackage: _package,
  ); // tray
  static const IconData searchEmpty = IconData(
    0xe30e,
    fontFamily: _regular,
    fontPackage: _package,
  ); // magnifyingGlassMinus
  static const IconData offline = IconData(
    0xe4f2,
    fontFamily: _regular,
    fontPackage: _package,
  ); // wifiSlash
  static const IconData circle = IconData(
    0xe18a,
    fontFamily: _regular,
    fontPackage: _package,
  ); // circle
  static const IconData dot = IconData(
    0xe18a,
    fontFamily: _fill,
    fontPackage: _package,
  ); // circle

  // Confidentialite et mentions
  static const IconData privacy = IconData(
    0xe40c,
    fontFamily: _regular,
    fontPackage: _package,
  ); // shieldCheck
  static const IconData cookie = IconData(
    0xe6ca,
    fontFamily: _regular,
    fontPackage: _package,
  ); // cookie
  static const IconData legal = IconData(
    0xe0b4,
    fontFamily: _regular,
    fontPackage: _package,
  ); // bank

  // Reseaux sociaux : logos pleins, poses en blanc sur la couleur de marque.
  static const IconData whatsapp = IconData(
    0xe5d0,
    fontFamily: _fill,
    fontPackage: _package,
  ); // whatsappLogo
  static const IconData facebook = IconData(
    0xe226,
    fontFamily: _fill,
    fontPackage: _package,
  ); // facebookLogo
  static const IconData instagram = IconData(
    0xe2d0,
    fontFamily: _fill,
    fontPackage: _package,
  ); // instagramLogo
  static const IconData tiktok = IconData(
    0xeaf2,
    fontFamily: _fill,
    fontPackage: _package,
  ); // tiktokLogo
  static const IconData youtube = IconData(
    0xe4fc,
    fontFamily: _fill,
    fontPackage: _package,
  ); // youtubeLogo
  static const IconData website = IconData(
    0xe288,
    fontFamily: _regular,
    fontPackage: _package,
  ); // globe
}

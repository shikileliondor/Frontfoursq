import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../privacy/presentation/consent_sheets.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/config/app_edition.dart';
import '../../../core/constants/app_assets.dart';
import '../../../app/routes.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/formatting/formatters.dart';
import '../../../core/presentation/ui.dart';
import '../../churches/data/church_repository.dart';
import '../../home/data/home_repository.dart';
import '../data/district_repository.dart';
import 'membership_provider.dart';

class DistrictSetupPage extends ConsumerStatefulWidget {
  const DistrictSetupPage({super.key});

  @override
  ConsumerState<DistrictSetupPage> createState() => _DistrictSetupPageState();
}

class _DistrictSetupPageState extends ConsumerState<DistrictSetupPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final districts = ref.watch(districtsProvider);
    // Eglise proposee par le panel (Parametres > eglise de lancement).
    final suggested = ref.watch(homeProvider).value?.launchChurch;
    final membership = ref.read(membershipProvider.notifier);
    final canCancel = membership.canCancelSetup;
    Future<void> cancel() async {
      await membership.cancelSetup();
      if (context.mounted) context.go(AppRoutes.home);
    }

    return PopScope(
      // Ouvert depuis l'accueil : le retour Android annule le changement.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && canCancel) cancel();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Choisir mon district'),
          leading: canCancel
              ? IconButton(
                  tooltip: 'Retour',
                  icon: const Icon(AppIcons.back),
                  onPressed: cancel,
                )
              : null,
          automaticallyImplyLeading: false,
        ),
        body: SafeArea(
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Étape 1/2',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(AppIcons.search),
                    hintText: 'Rechercher un district',
                  ),
                ),
              ),
              if (suggested != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: _SuggestedChurchCard(church: suggested),
                ),
              Expanded(
                child: districts.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => ErrorState(
                    error: error,
                    onRetry: () => ref.invalidate(districtsProvider),
                  ),
                  data: (items) {
                    final query = normalizeForSearch(_query);
                    final visible = items
                        .where(
                          (item) =>
                              !_isPendingAttachment(item.name) &&
                              normalizeForSearch(item.name).contains(query),
                        )
                        .toList();
                    return ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: visible.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final district = visible[index];
                        return ListTile(
                          title: Text(district.name),
                          trailing: const Icon(AppIcons.chevronRight),
                          onTap: () => context.go(
                            AppRoutes.setupChurch,
                            extra: district,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              TextButton(
                onPressed: () async {
                  await ref
                      .read(membershipProvider.notifier)
                      .continueAsVisitor();
                  if (context.mounted) context.go(AppRoutes.home);
                },
                child: const Text('Je découvre Foursquare'),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

class ChurchSetupPage extends ConsumerStatefulWidget {
  const ChurchSetupPage({required this.district, super.key});

  final District district;

  @override
  ConsumerState<ChurchSetupPage> createState() => _ChurchSetupPageState();
}

class _ChurchSetupPageState extends ConsumerState<ChurchSetupPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final churches = ref.watch(churchesByDistrictProvider(widget.district.id));
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.go(AppRoutes.setupDistrict),
          icon: const Icon(AppIcons.back),
          tooltip: 'Revenir aux districts',
        ),
        title: const Text('Choisir mon église'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Étape 2/2 · ${widget.district.name}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: const InputDecoration(
                  prefixIcon: Icon(AppIcons.search),
                  hintText: 'Rechercher une église',
                ),
              ),
            ),
            Expanded(
              child: churches.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => ErrorState(
                  error: error,
                  onRetry: () => ref.invalidate(
                    churchesByDistrictProvider(widget.district.id),
                  ),
                ),
                data: (items) {
                  final visible = items
                      .where((church) => church.matches(_query))
                      .toList();
                  if (visible.isEmpty) {
                    return const Center(child: Text('Aucune église trouvée'));
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final church = visible[index];
                      return ListTile(
                        title: Text(church.name),
                        subtitle: Text(
                          church.locationLine ?? widget.district.name,
                        ),
                        trailing: const Icon(AppIcons.check),
                        onTap: () async {
                          final confirmed = await showChurchConsentSheet(
                            context,
                            church.name,
                          );
                          if (confirmed == null) return;
                          final membership = ref.read(
                            membershipProvider.notifier,
                          );
                          if (confirmed) {
                            await membership.selectChurch(
                              districtId: widget.district.id,
                              districtName: widget.district.name,
                              churchId: church.id,
                              churchName: church.name,
                            );
                          } else {
                            await membership.continueAsVisitor();
                          }
                          if (context.mounted) context.go(AppRoutes.home);
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Raccourci vers l'eglise suggeree, avec la meme mention legale que la liste.
class _SuggestedChurchCard extends ConsumerWidget {
  const _SuggestedChurchCard({required this.church});

  final LockedChurch church;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: const Icon(AppIcons.church, color: AppColors.red),
        title: Text(church.name),
        subtitle: Text('Église suggérée · ${church.districtName}'),
        trailing: const Icon(AppIcons.chevronRight),
        onTap: () async {
          final confirmed = await showChurchConsentSheet(context, church.name);
          if (confirmed == null) return;
          final membership = ref.read(membershipProvider.notifier);
          if (confirmed) {
            await membership.selectChurch(
              districtId: church.districtId,
              districtName: church.districtName,
              churchId: church.id,
              churchName: church.name,
            );
          } else {
            await membership.continueAsVisitor();
          }
          if (context.mounted) context.go(AppRoutes.home);
        },
      ),
    );
  }
}

bool _isPendingAttachment(String name) {
  final normalized = normalizeForSearch(name);
  return normalized.contains('rattachement') &&
      normalized.contains('confirmer');
}

/// Edition pilote : une seule eglise proposee, avec la meme mention legale
/// que le choix dans la liste. Refuser revient au mode visiteur.
class PilotChurchSetupPage extends ConsumerWidget {
  const PilotChurchSetupPage({required this.church, super.key});

  final LockedChurch church;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membership = ref.read(membershipProvider.notifier);
    final canCancel = membership.canCancelSetup;
    Future<void> cancel() async {
      // Le routeur se reconstruit et rouvre l'accueil.
      await membership.cancelSetup();
    }

    Future<void> join() async {
      final confirmed = await showChurchConsentSheet(context, church.name);
      if (confirmed == null) return;
      if (confirmed) {
        await membership.selectChurch(
          districtId: church.districtId,
          districtName: church.districtName,
          churchId: church.id,
          churchName: church.name,
        );
      } else {
        await membership.continueAsVisitor();
      }
      // Pas de context.go : le routeur se reconstruit et ouvre l'accueil.
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && canCancel) cancel();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: canCancel
              ? IconButton(
                  tooltip: 'Retour',
                  icon: const Icon(AppIcons.back),
                  onPressed: cancel,
                )
              : null,
          automaticallyImplyLeading: false,
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Image.asset(
                    AppAssets.logo,
                    key: const Key('pilot-church-logo'),
                    width: 112,
                    height: 112,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  church.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  church.districtName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: join,
                  child: const Text('Rejoindre mon église'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

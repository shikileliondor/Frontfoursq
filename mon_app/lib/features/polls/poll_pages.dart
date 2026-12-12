import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_shell.dart';
import '../../app/routes.dart';
import '../../core/formatting/formatters.dart';
import '../../core/network/api_client.dart';
import '../../core/network/json.dart';
import '../../core/presentation/refreshable_scroll_view.dart';
import '../../core/presentation/ui.dart';
import '../home/data/home_repository.dart';
import '../membership/presentation/membership_provider.dart';
import 'polls.dart';
import '../../core/constants/app_icons.dart';

class HomePollCard extends StatefulWidget {
  const HomePollCard({required this.poll, super.key});
  final Poll poll;

  @override
  State<HomePollCard> createState() => _HomePollCardState();
}

class _HomePollCardState extends State<HomePollCard> with WidgetsBindingObserver {
  Timer? _timer;
  bool _visible = false;

  void _scheduleExpiry() {
    _timer?.cancel();
    final remaining = widget.poll.closesAt?.difference(DateTime.now());
    _visible = widget.poll.id.isNotEmpty && (remaining == null || remaining > Duration.zero);
    if (_visible && remaining != null) {
      _timer = Timer(remaining, () => setState(_scheduleExpiry));
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleExpiry();
  }

  @override
  void didUpdateWidget(HomePollCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleExpiry();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(_scheduleExpiry);
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => !_visible
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: AppCard(
            child: ListTile(
              leading: const Icon(AppIcons.polls),
              title: Text(widget.poll.title),
              subtitle: const Text('Sondage en cours'),
              trailing: const Icon(AppIcons.chevronRight),
              onTap: () => context.push(AppRoutes.poll(widget.poll.id)),
            ),
          ),
        );
}

class PollsPage extends ConsumerStatefulWidget {
  const PollsPage({super.key});

  @override
  ConsumerState<PollsPage> createState() => _PollsPageState();
}

class _PollsPageState extends ConsumerState<PollsPage> {
  String _state = 'active';

  @override
  Widget build(BuildContext context) {
    final provider = pollsProvider(_state);
    final churchId = ref.watch(membershipProvider.select((profile) => profile.churchId));
    return Scaffold(
      bottomNavigationBar: const AppBottomNavigationBar(currentIndex: 3),
      body: RefreshableScrollView(
        // Changer d'onglet « En cours / Clôturés » remonte en haut de liste.
        key: ValueKey((churchId, _state)),
        onRefresh: () => ref.refresh(provider.future),
        slivers: [
          const SliverToBoxAdapter(child: DetailTopBar(title: 'Sondages')),
          SliverToBoxAdapter(
            child: Center(
              child: SegmentedButton(
                segments: const [
                  ButtonSegment(value: 'active', label: Text('En cours')),
                  ButtonSegment(value: 'closed', label: Text('Clôturés')),
                ],
                selected: {_state},
                onSelectionChanged: (values) => setState(() => _state = values.single),
              ),
            ),
          ),
          if (churchId == null)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(icon: AppIcons.church, title: 'Choisissez une église dans votre profil'),
            )
          else
            ...ref.watch(provider).when(
              loading: () => const [SliverFillRemaining(hasScrollBody: false, child: LoadingState())],
              error: (error, _) => [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: ErrorState(error: error, onRetry: () => ref.invalidate(provider)),
                ),
              ],
              data: (polls) => [
                if (polls.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: AppIcons.polls,
                      title: _state == 'active' ? 'Aucun sondage en cours' : 'Aucun sondage clôturé',
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.all(20),
                    sliver: SliverList.separated(
                      itemCount: polls.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final poll = polls[index];
                        final closesAt = poll.closesAt;
                        return AppCard(
                          child: ListTile(
                            title: Text(poll.title),
                            subtitle: closesAt == null ? null : Text('Clôture · ${_dateTime(closesAt)}'),
                            trailing: const Icon(AppIcons.chevronRight),
                            onTap: () => context.push(AppRoutes.poll(poll.id)),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class PollDetailPage extends ConsumerWidget {
  const PollDetailPage({required this.id, super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = pollProvider(id);
    final churchId = ref.watch(membershipProvider.select((profile) => profile.churchId));
    return Scaffold(
      bottomNavigationBar: const AppBottomNavigationBar(currentIndex: 3),
      body: RefreshableScrollView(
        onRefresh: () async {
          final poll = await ref.refresh(provider.future);
          if (context.mounted) ref.invalidate(pollResultsProvider(poll.id));
        },
        slivers: [
          const SliverToBoxAdapter(child: DetailTopBar(title: 'Sondage')),
          ...ref.watch(provider).when(
            loading: () => const [SliverFillRemaining(hasScrollBody: false, child: LoadingState())],
            error: (error, _) => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: ErrorState(error: error, onRetry: () => ref.invalidate(provider)),
              ),
            ],
            // `poll` dans la cle : une fiche rechargee repart d'un formulaire
            // vierge, ses questions ont pu changer.
            data: (poll) => [_PollContent(key: ValueKey((id, churchId, poll)), initial: poll)],
          ),
        ],
      ),
    );
  }
}

class _PollContent extends ConsumerStatefulWidget {
  const _PollContent({required this.initial, super.key});
  final Poll initial;

  @override
  ConsumerState<_PollContent> createState() => _PollContentState();
}

class _PollContentState extends ConsumerState<_PollContent> {
  Poll? _fresh;
  Poll get _poll => _fresh ?? widget.initial;
  late List<Set<int>> _answers = _emptyAnswers();
  List<Set<int>> _emptyAnswers() => List.generate(_poll.questions.length, (_) => <int>{});
  bool _busy = false;
  bool _finished = false;
  bool _mustReload = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    // Deja repondu depuis ce telephone : pas de second formulaire.
    if (ref.read(pollRepositoryProvider).hasVoted(widget.initial.id)) {
      _finished = true;
      _fresh = widget.initial;
      _message = 'Vous avez déjà répondu à ce sondage.';
    }
  }

  Future<void> _reload() async {
    setState(() => _busy = true);
    try {
      final fresh = await ref.read(pollRepositoryProvider).detail(_poll.id);
      if (!mounted) return;
      setState(() {
        _fresh = fresh;
        _answers = _emptyAnswers();
        _mustReload = false;
        if (!_finished) _message = 'Les questions ont changé. Répondez au sondage mis à jour.';
      });
      ref.invalidate(pollResultsProvider(_poll.id));
    } on ApiException catch (error) {
      if (mounted) setState(() => _message = error.userMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _vote() async {
    if (_busy || _mustReload || !_poll.isOpen) return;
    if (_answers.any((choices) => choices.isEmpty)) {
      setState(() => _message = 'Répondez à chaque question avant de voter.');
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await ref.read(pollRepositoryProvider).vote(_poll, _answers);
      if (!mounted) return;
      await _finish('Votre vote a été enregistré.');
    } on ApiException catch (error) {
      if (!mounted) return;
      switch (error.code) {
        case 'ALREADY_VOTED':
          await ref.read(pollRepositoryProvider).markVoted(_poll.id);
          await _finish('Vous avez déjà répondu à ce sondage.');
        case 'POLL_CLOSED':
          await _finish('Ce sondage est clôturé.');
        case 'POLL_CHANGED':
          setState(() => _mustReload = true);
          await _reload();
        default:
          setState(() => _message = error.userMessage);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finish(String message) async {
    setState(() {
      _finished = true;
      _message = message;
    });
    ref.invalidate(homeProvider);
    ref.invalidate(pollsProvider('active'));
    ref.invalidate(pollsProvider('closed'));
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final poll = _poll;
    final closesAt = poll.closesAt;
    // Une tranche de la page (CustomScrollView), pour le rechargement.
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      sliver: SliverList.list(
        children: [
          Text(poll.title, style: Theme.of(context).textTheme.headlineSmall),
          if (poll.description case final description?) Text(description),
          if (closesAt != null) Text('Clôture · ${_dateTime(closesAt)}'),
          const SizedBox(height: 16),
          if (_message case final message?) Text(message),
          if (_mustReload || (_finished && _fresh == null && !_busy))
            TextButton(
              onPressed: _busy ? null : _reload,
              child: Text(_busy ? 'Chargement…' : 'Recharger le sondage'),
            )
          else if (!_finished && poll.isOpen && poll.questions.isNotEmpty) ...[
            for (final (index, question) in poll.questions.indexed) _question(index, question),
            FilledButton(
              onPressed: _busy ? null : _vote,
              child: Text(_busy ? 'Envoi…' : 'Voter'),
            ),
          ] else if (!poll.isOpen && !_finished)
            const Text('Ce sondage est clôturé.'),
          if (poll.resultsAvailable)
            _PollResultsView(poll: poll)
          else if (!poll.isOpen)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text('Les résultats ne sont pas encore publiés.'),
            ),
        ],
      ),
    );
  }

  Widget _question(int index, PollQuestion question) {
    final choices = _answers[index];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(question.label),
            if (question.multiple)
              for (final (choice, label) in question.options.indexed)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(label),
                  value: choices.contains(choice),
                  onChanged: _busy ? null : (selected) => setState(() {
                    if (selected == true) {
                      choices.add(choice);
                    } else {
                      choices.remove(choice);
                    }
                  }),
                )
            else
              RadioGroup<int>(
                groupValue: choices.firstOrNull,
                onChanged: (choice) => setState(() {
                  choices.clear();
                  if (choice != null) choices.add(choice);
                }),
                child: Column(
                  children: [
                    for (final (choice, label) in question.options.indexed)
                      RadioListTile<int>(
                        contentPadding: EdgeInsets.zero,
                        value: choice,
                        enabled: !_busy,
                        title: Text(label),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PollResultsView extends ConsumerWidget {
  const _PollResultsView({required this.poll});
  final Poll poll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = pollResultsProvider(poll.id);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: ref.watch(provider).when(
        loading: () => const LoadingState(),
        error: (error, _) => ErrorState(error: error, onRetry: () => ref.invalidate(provider)),
        data: (results) => AppCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader('Résultats'),
              Text(
                '${results.participants} participant${results.participants > 1 ? 's' : ''}',
              ),
              if (results.questions.isEmpty) const Text('Aucun résultat par choix.'),
              for (final (index, result) in results.questions.indexed) ...[
                const SizedBox(height: 16),
                Text(
                  readString(result, ['label']) ??
                      (poll.questions.length > index ? poll.questions[index].label : 'Question ${index + 1}'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (index < poll.questions.length && poll.questions[index].multiple)
                  const Text(
                    'Plusieurs réponses possibles : le total peut dépasser 100 %',
                    style: TextStyle(fontSize: 12.5),
                  ),
                for (final (choiceIndex, choice) in readList(result, 'choices').indexed)
                  _ResultBar(
                    label: readString(choice, ['label']) ?? _choiceLabel(index, choiceIndex),
                    votes: int.tryParse(readString(choice, ['votes']) ?? '') ?? 0,
                    percentage: double.tryParse(readString(choice, ['percentage']) ?? '') ?? 0,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _choiceLabel(int question, int index) {
    if (question < poll.questions.length && index < poll.questions[question].options.length) {
      return poll.questions[question].options[index];
    }
    return 'Choix ${index + 1}';
  }
}

/// Une ligne de resultat : libelle, barre horizontale, votes et pourcentage.
class _ResultBar extends StatelessWidget {
  const _ResultBar({required this.label, required this.votes, required this.percentage});

  final String label;
  final int votes;
  final double percentage;

  @override
  Widget build(BuildContext context) {
    final percent = percentage % 1 == 0
        ? percentage.toStringAsFixed(0)
        : percentage.toStringAsFixed(1).replaceAll('.', ',');
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label)),
              Text('$percent % · $votes vote${votes > 1 ? 's' : ''}'),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (percentage / 100).clamp(0.0, 1.0),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }
}

String _dateTime(DateTime date) => '${FrenchDates.date(date)} à ${FrenchDates.time(date)}';

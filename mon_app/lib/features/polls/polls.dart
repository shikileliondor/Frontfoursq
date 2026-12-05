import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_client.dart';
import '../../core/network/json.dart';
import '../../core/network/paged.dart';
import '../membership/presentation/membership_provider.dart';
import '../onboarding/presentation/providers/onboarding_providers.dart';
import '../privacy/data/privacy_repository.dart' show uuidV4;

final pollRepositoryProvider = Provider<PollRepository>(
  (ref) => PollRepository(ref.watch(apiClientProvider), ref.watch(sharedPreferencesProvider)),
);

final pollsProvider = FutureProvider.autoDispose.family<List<Poll>, String>((ref, state) {
  final churchId = ref.watch(membershipProvider.select((profile) => profile.churchId));
  return churchId == null
      ? const <Poll>[]
      : ref.watch(pollRepositoryProvider).list(churchId, state);
});

final pollProvider = FutureProvider.autoDispose.family<Poll, String>((ref, id) {
  ref.watch(membershipProvider.select((profile) => profile.churchId));
  return ref.watch(pollRepositoryProvider).detail(id);
});

final pollResultsProvider = FutureProvider.autoDispose.family<PollResults, String>((ref, id) {
  ref.watch(membershipProvider.select((profile) => profile.churchId));
  return ref.watch(pollRepositoryProvider).results(id);
});

class Poll {
  Poll.fromJson(Map<String, dynamic> json)
    : id = readString(json, ['id', 'uuid']) ?? '',
      title = readString(json, ['title']) ?? 'Sondage',
      description = readText(json, ['description']),
      closesAt = readDate(json, ['closes_at']),
      isOpen = json['is_open'] == true,
      resultsAvailable = json['results_available'] == true,
      version = json['question_version'],
      questions = readList(json, 'questions').map(PollQuestion.fromJson).toList();

  final String id;
  final String title;
  final String? description;
  final DateTime? closesAt;
  final bool isOpen;
  final bool resultsAvailable;
  final Object? version;
  final List<PollQuestion> questions;
}

class PollQuestion {
  PollQuestion.fromJson(Map<String, dynamic> json)
    : label = readString(json, ['label', 'question', 'text', 'title']) ?? 'Question',
      multiple = json['type'] == 'multiple',
      options = [
        if ((json['options'] ?? json['choices']) case final List options)
          for (final option in options)
            if (option is String)
              option
            else if (option is Map<String, dynamic>)
              readString(option, ['label', 'text', 'title']) ?? '',
      ];

  final String label;
  final bool multiple;
  final List<String> options;
}

/// `GET /polls/{id}/results` : `{total, questions: [{label, choices: [{label,
/// votes, percentage}]}]}`. `total` compte les participants.
class PollResults {
  PollResults.fromJson(Map<String, dynamic> json)
    : participants = int.tryParse(readString(json, ['total']) ?? '') ?? 0,
      questions = readList(json, 'questions');

  final int participants;
  final List<Map<String, dynamic>> questions;
}

class PollRepository {
  PollRepository(this._api, this._preferences);

  static const _installationKey = 'poll_installation_id';

  /// Sondages deja repondus depuis ce telephone : l'API n'offre pas de route
  /// « ai-je vote ? », l'app s'en souvient seule.
  static const _votedKey = 'poll_voted_ids';
  final ApiClient _api;
  final SharedPreferences _preferences;
  Future<String>? _installation;

  bool hasVoted(String pollId) =>
      _preferences.getStringList(_votedKey)?.contains(pollId) ?? false;

  Future<void> markVoted(String pollId) async {
    final voted = _preferences.getStringList(_votedKey) ?? const <String>[];
    if (voted.contains(pollId)) return;
    await _preferences.setStringList(_votedKey, [...voted, pollId]);
  }

  Future<List<Poll>> list(String churchId, String state) => fetchAllPages(
    (page) => _api.get('/polls', query: {
      'for_church_id': churchId,
      'state': state,
      'page': '$page',
    }),
    Poll.fromJson,
  );

  String _path(String id) => '/polls/${Uri.encodeComponent(id)}';

  Future<Poll> detail(String id) async {
    final response = await _api.get(_path(id), allowCached: false);
    return Poll.fromJson(response.object ?? (throw const ApiException('Sondage introuvable')));
  }

  Future<PollResults> results(String id) async {
    final response = await _api.get('${_path(id)}/results');
    return PollResults.fromJson(response.object ?? (throw const ApiException('Résultats indisponibles')));
  }

  Future<String> _installationId() async {
    final stored = _preferences.getString(_installationKey);
    if (stored != null) return stored;
    final id = uuidV4();
    if (!await _preferences.setString(_installationKey, id)) {
      await _preferences.remove(_installationKey);
      throw const ApiException('Impossible de conserver l’identifiant de vote');
    }
    return id;
  }

  Future<void> vote(Poll poll, List<Set<int>> answers) async {
    late final String installationId;
    try {
      installationId = await (_installation ??= _installationId());
    } catch (_) {
      _installation = null;
      rethrow;
    }
    await _api.post('${_path(poll.id)}/vote', {
      'installation_id': installationId,
      'question_version': poll.version,
      'answers': [for (final choices in answers) choices.toList()..sort()],
    });
    await markVoted(poll.id);
  }
}

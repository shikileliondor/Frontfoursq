import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursquare_civ/app/router.dart';
import 'package:foursquare_civ/core/network/api_client.dart';
import 'package:foursquare_civ/features/courses/course_pages.dart';
import 'package:foursquare_civ/features/events/data/event_repository.dart';
import 'package:foursquare_civ/features/events/presentation/pages/event_detail_page.dart';
import 'package:foursquare_civ/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:foursquare_civ/features/polls/polls.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _ok(Object data, {int status = 200, int lastPage = 1}) =>
    http.Response(
      jsonEncode({
        'success': true,
        'data': data,
        'meta': {'last_page': lastPage},
      }),
      status,
      // Comme Laravel : sans charset, `http` encode en latin-1 et casse les accents.
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

ApiClient _api(http.Response Function(http.Request) handle) => ApiClient(
  baseUrl: 'https://example.test/api/v1',
  client: MockClient((request) async => handle(request)),
);

Future<ProviderContainer> _pump(
  WidgetTester tester,
  ApiClient api,
  String route, {
  Map<String, Object> extraPreferences = const {},
}) async {
  SharedPreferences.setMockInitialValues({
    'has_completed_onboarding': true,
    'membership_configured': true,
    'membership_church_id': 'church-uuid',
    ...extraPreferences,
  });
  final preferences = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(preferences),
      apiClientProvider.overrideWithValue(api),
    ],
  );
  addTearDown(container.dispose);
  final router = container.read(appRouterProvider)..go(route);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  test('vote sends zero-based choices in question order with its version', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final bodies = <Object?>[];
    final api = _api((request) {
      expect(request.url.path, '/api/v1/polls/poll-uuid/vote');
      bodies.add(jsonDecode(request.body));
      return _ok({});
    });
    final poll = Poll.fromJson({
      'id': 'poll-uuid',
      'question_version': 4,
      'questions': [
        {'type': 'single', 'options': ['A', 'B']},
        {'type': 'multiple', 'options': ['A', 'B', 'C']},
      ],
    });
    await PollRepository(api, preferences).vote(poll, [{0}, {2, 0}]);
    await PollRepository(api, preferences).vote(poll, [{0}, {0, 2}]);
    final body = bodies.first! as Map<String, dynamic>;
    expect(body['question_version'], 4);
    expect(body['answers'], [[0], [0, 2]]);
    expect(body['installation_id'], matches(RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    )));
    expect(bodies.last, body);
  });

  test('annual calendar follows last_page with the same inclusive bounds', () async {
    final pages = <String?>[];
    final api = _api((request) {
      expect(request.url.path, '/api/v1/events');
      final query = request.url.queryParameters;
      // Perimetre national + district + eglise, comme /home.
      expect(query['for_church_id'], 'church-uuid');
      expect(query['church_id'], isNull);
      expect(query['per_page'], '100');
      expect(query['from'], '2026-01-01');
      expect(query['to'], '2026-12-31');
      pages.add(query['page']);
      return _ok([
        {'id': 'event-${query['page']}', 'start_at': '2025-12-31', 'end_at': '2026-01-02'},
      ], lastPage: 3);
    });
    final events = await EventRepository(api).fetchAnnualCalendar('church-uuid', 2026);
    expect(pages, ['1', '2', '3']);
    expect(events.map((event) => event.id), ['event-1', 'event-2', 'event-3']);
  });

  testWidgets('course session opens the existing event detail by UUID', (tester) async {
    final paths = <String>[];
    final api = _api((request) {
      paths.add(request.url.path);
      return switch (request.url.path) {
        '/api/v1/courses/course-uuid' => _ok({
          'id': 'course-uuid',
          'title': 'Cours biblique',
          'sessions': [
            {'id': 'session-uuid', 'event_id': 'event-uuid', 'title': 'Session du soir'},
          ],
        }),
        '/api/v1/events/event-uuid' => _ok({'id': 'event-uuid', 'title': 'Fiche de la session'}),
        _ => _ok({}),
      };
    });
    await _pump(tester, api, '/courses/course-uuid');
    await tester.ensureVisible(find.text('Session du soir'));
    await tester.tap(find.text('Session du soir'));
    await tester.pumpAndSettle();
    expect(find.byType(EventDetailPage), findsOneWidget);
    expect(find.text('Fiche de la session'), findsOneWidget);
    expect(paths, contains('/api/v1/events/event-uuid'));
  });

  test('a programme pasted from a spreadsheet drops its header row', () {
    // Programme reel de l'API : colonnes separees par des tabulations.
    final course = Course.fromJson({
      'id': 'course-uuid',
      'programme': 'Séance\tEnseignement\n'
          '01\tIntroduction générale à la Bible\n'
          '02\tSurvol de l\'Ancien Testament\n'
          '08\tÉvaluation des connaissances',
    });
    expect(course.program, [
      ('Séance 01', 'Introduction générale à la Bible'),
      ('Séance 02', "Survol de l'Ancien Testament"),
      ('Séance 08', 'Évaluation des connaissances'),
    ]);
    // Sans en-tete, chaque ligne reste un enseignement.
    expect(Course.fromJson({'programme': '1\tPrière\n2\tLouange'}).program, [
      ('1', 'Prière'),
      ('2', 'Louange'),
    ]);
  });

  test('a programme with one teaching per line is unchanged', () {
    final course = Course.fromJson({
      'id': 'course-uuid',
      'programme': 'Introduction générale à la Bible\n\n'
          "Survol de l'Ancien Testament\n",
    });
    expect(course.program, [
      (null, 'Introduction générale à la Bible'),
      (null, "Survol de l'Ancien Testament"),
    ]);
  });

  for (final route in ['/polls', '/polls/poll-uuid', '/courses', '/courses/course-uuid']) {
    testWidgets('$route keeps the tab bar on « Mon église »', (tester) async {
      final api = _api((request) => switch (request.url.path) {
        '/api/v1/courses/course-uuid' => _ok({'id': 'course-uuid', 'title': 'Cours'}),
        '/api/v1/polls/poll-uuid' => _ok({'id': 'poll-uuid', 'title': 'Sondage'}),
        _ => _ok([]),
      });
      await _pump(tester, api, route);
      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(bar.selectedIndex, 3);
    });
  }

  testWidgets('pulling down the course detail fetches it again', (tester) async {
    var calls = 0;
    final api = _api((request) {
      if (request.url.path != '/api/v1/courses/course-uuid') return _ok({});
      calls++;
      return _ok({'id': 'course-uuid', 'title': 'Cours biblique $calls'});
    });
    await _pump(tester, api, '/courses/course-uuid');
    expect(find.text('Cours biblique 1'), findsOneWidget);
    await tester.fling(find.text('Cours biblique 1'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('Cours biblique 2'), findsOneWidget);
  });

  // (route, requete rechargee, fiche seule ou liste)
  for (final (route, path, single) in [
    ('/polls', '/api/v1/polls', false),
    ('/polls/poll-uuid', '/api/v1/polls/poll-uuid', true),
    ('/courses', '/api/v1/courses', false),
  ]) {
    testWidgets('pulling down $route fetches it again', (tester) async {
      var calls = 0;
      final api = _api((request) {
        if (request.url.path != path) return _ok([]);
        calls++;
        final item = {'id': 'item-uuid', 'title': 'Titre $calls'};
        return _ok(single ? item : [item]);
      });
      await _pump(tester, api, route);
      expect(find.text('Titre 1'), findsOneWidget);
      await tester.fling(find.text('Titre 1'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(calls, 2);
      expect(find.text('Titre 2'), findsOneWidget);
    });
  }

  testWidgets('required boolean accepts Non and sends JSON false', (tester) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Object? body;
    final api = _api((request) {
      if (request.method == 'POST') {
        expect(request.url.path, '/api/v1/events/event-uuid/register');
        body = jsonDecode(request.body);
        return _ok({'message': 'Inscription confirmée'}, status: 201);
      }
      return _ok({
        'id': 'event-uuid',
        'title': 'Événement',
        'registration_enabled': true,
        'registration_open': true,
        'registration_form_version': 7,
        'registration_fields': [
          {'id': 'field-uuid', 'label': 'Besoin de transport ?', 'type': 'boolean', 'required': true},
        ],
      });
    });
    await _pump(tester, api, '/event/event-slug');
    await tester.tap(find.text('S’inscrire'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Jean Koffi');
    await tester.enterText(find.byType(TextFormField).at(1), '0701020304');
    await tester.ensureVisible(find.text('Non'));
    await tester.tap(find.text('Non'));
    await tester.ensureVisible(find.text('Envoyer l’inscription'));
    // Rien ne part tant que la politique n'est pas acceptee.
    await tester.tap(find.text('Envoyer l’inscription'));
    await tester.pumpAndSettle();
    expect(body, isNull);
    await _acceptPolicy(tester);
    await tester.tap(find.text('Envoyer l’inscription'));
    await tester.pumpAndSettle();
    final payload = body! as Map<String, dynamic>;
    expect(payload['registration_form_version'], 7);
    expect(payload['answers'], {'field-uuid': false});
    expect(payload.containsKey('church_name'), isFalse);
    expect(find.text('Inscription confirmée'), findsOneWidget);
  });

  testWidgets('church is sent only with its own consent, which is recorded', (tester) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final registrations = <Map<String, dynamic>>[];
    final consents = <Map<String, dynamic>>[];
    final api = _api((request) {
      if (request.method == 'POST') {
        final sent = jsonDecode(request.body) as Map<String, dynamic>;
        if (request.url.path == '/api/v1/privacy/consents') {
          consents.add(sent);
          return _ok({}, status: 201);
        }
        expect(request.url.path, '/api/v1/events/event-uuid/register');
        registrations.add(sent);
        return _ok({'message': 'Inscription confirmée'}, status: 201);
      }
      return _ok({
        'id': 'event-uuid',
        'title': 'Événement',
        'registration_enabled': true,
        'registration_open': true,
      });
    });
    await _pump(
      tester,
      api,
      '/event/event-slug',
      extraPreferences: {'membership_church_name': 'Église Centrale'},
    );

    const pickChurch = 'Indiquer mon église : Église Centrale';
    Future<void> fillAndSend({required bool churchConsent}) async {
      await tester.tap(find.text('S’inscrire'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'Jean Koffi');
      await tester.enterText(find.byType(TextFormField).at(1), '0701020304');
      // Le champ eglise reste vide tant que la personne ne le demande pas ;
      // il garde ensuite sa valeur, mais pas le consentement.
      if (find.text(pickChurch).evaluate().isNotEmpty) {
        await tester.ensureVisible(find.text(pickChurch));
        await tester.tap(find.text(pickChurch));
        await tester.pumpAndSettle();
      }
      final consentBox = find.byWidgetPredicate(
        (widget) => widget is CheckboxListTile && widget.title is Text &&
            (widget.title! as Text).data!.startsWith('J’accepte que mon église'),
      );
      expect(tester.widget<CheckboxListTile>(consentBox).value, isFalse);
      if (churchConsent) {
        final consent = find.text('J’accepte que mon église soit enregistrée avec cette inscription.');
        await tester.ensureVisible(consent);
        await tester.tap(consent);
        await tester.pumpAndSettle();
      }
      await _acceptPolicy(tester);
      await tester.tap(find.text('Envoyer l’inscription'));
      await tester.pumpAndSettle();
    }

    await fillAndSend(churchConsent: false);
    expect(registrations.single.containsKey('church_name'), isFalse);
    expect(registrations.single.containsKey('church_id'), isFalse);
    expect(consents, isEmpty);

    await fillAndSend(churchConsent: true);
    expect(registrations.last['church_name'], 'Église Centrale');
    expect(registrations.last['church_id'], 'church-uuid');
    expect(consents.single['purpose'], 'EVENT_CHURCH_ASSOCIATION');
    expect(consents.single['church_id'], 'church-uuid');
    expect(consents.single['event_id'], 'event-uuid');
  });

  test('poll results read the participant count from total', () {
    final results = PollResults.fromJson({
      'total': 12,
      'questions': [
        {
          'choices': [
            {'label': 'Oui', 'votes': 9, 'percentage': 75},
          ],
        },
      ],
    });
    expect(results.participants, 12);
    expect(results.questions.single['choices'], isA<List<dynamic>>());
  });

  test('a vote is remembered on this phone', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final api = _api((_) => _ok({}));
    final repository = PollRepository(api, preferences);
    final poll = Poll.fromJson({
      'id': 'poll-uuid',
      'questions': [
        {'type': 'single', 'options': ['A', 'B']},
      ],
    });
    expect(repository.hasVoted('poll-uuid'), isFalse);
    await repository.vote(poll, [{1}]);
    expect(PollRepository(api, preferences).hasVoted('poll-uuid'), isTrue);
    expect(repository.hasVoted('other-poll'), isFalse);
  });
}

Future<void> _acceptPolicy(WidgetTester tester) async {
  final policy = find.text(
    'J’ai lu la Politique de confidentialité et je demande mon inscription à cet événement.',
  );
  await tester.ensureVisible(policy);
  await tester.tap(policy);
  await tester.pumpAndSettle();
}

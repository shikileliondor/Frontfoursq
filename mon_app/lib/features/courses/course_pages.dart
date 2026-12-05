import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/network/api_client.dart';
import '../../core/network/json.dart';
import '../../core/network/paged.dart';
import '../../core/presentation/cover_image.dart';
import '../../core/presentation/external_actions.dart';
import '../../core/presentation/ui.dart';
import '../events/data/event_repository.dart';
import '../events/domain/models/event.dart';
import '../membership/presentation/membership_provider.dart';

final _catalogProvider = FutureProvider.autoDispose<List<Course>>((ref) {
  final churchId = ref.watch(membershipProvider.select((profile) => profile.churchId));
  if (churchId == null) return const <Course>[];
  final api = ref.watch(apiClientProvider);
  return fetchAllPages(
    (page) => api.get('/courses', query: {
      'for_church_id': churchId,
      'per_page': '100',
      'page': '$page',
    }),
    Course.fromJson,
  );
});

final _courseProvider = FutureProvider.autoDispose.family<Course, String>((ref, id) async {
  ref.watch(membershipProvider.select((profile) => profile.churchId));
  final response = await ref.watch(apiClientProvider).get('/courses/${Uri.encodeComponent(id)}');
  return Course.fromJson(response.object ?? (throw const ApiException('Formation introuvable')));
});

/// Un support PDF publie (`documents` de `GET /courses/{id}`).
class CourseDocument {
  const CourseDocument({required this.title, required this.url, this.fileSize});

  final String title;
  final String url;

  /// Taille en octets, `null` si inconnue.
  final int? fileSize;
}

/// `GET /courses` (catalogue) et `GET /courses/{id}` (fiche complete).
class Course {
  Course.fromJson(Map<String, dynamic> json)
    : id = readString(json, ['id']) ?? '',
      title = readString(json, ['title']) ?? 'Formation biblique',
      description = readText(json, ['description']),
      objectives = readText(json, ['objectives']),
      trainer = readString(json, ['trainer']),
      duration = readString(json, ['duration']),
      level = readString(json, ['level']),
      requirements = readText(json, ['requirements']),
      categoryId = readString(readMap(json, 'category'), ['id']) ?? readString(json, ['category_id']),
      categoryName = readString(readMap(json, 'category'), ['name']),
      coverUrl = readMediaUrl(json, ['cover']),
      program = _program(json['programme']),
      documents = [
        for (final item in readList(json, 'documents'))
          if (readString(item, ['url']) case final url?)
            CourseDocument(
              title: readString(item, ['title']) ?? 'Support de cours (PDF)',
              url: url,
              fileSize: int.tryParse(readString(item, ['file_size']) ?? ''),
            ),
      ],
      sessions = readList(json, 'sessions').map((session) {
        final event = readMap(session, 'event');
        return eventFromJson({
          ...session,
          ...?event,
          'id': readString(session, ['event_id', 'event_uuid']) ??
              readString(event ?? session, ['id', 'uuid']),
        });
      }).where((session) => session.id.isNotEmpty).toList();

  final String id;
  final String title;
  final String? description;
  final String? objectives;
  final String? trainer;
  final String? duration;
  final String? level;
  final String? requirements;
  final String? categoryId;
  final String? categoryName;
  final String? coverUrl;
  final List<(String?, String?)> program;
  final List<CourseDocument> documents;
  final List<Event> sessions;

  /// Le programme est un texte libre ; une ligne par enseignement.
  static List<(String?, String?)> _program(Object? raw) {
    if (raw is String && raw.trim().isNotEmpty) {
      return [
        for (final line in plainText(raw).split('\n'))
          if (line.trim().isNotEmpty) (null, line.trim()),
      ];
    }
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is String)
          (null, plainText(item))
        else if (item is Map<String, dynamic>)
          (readString(item, ['title', 'label', 'name']), readText(item, ['description', 'content', 'text'])),
    ].where((item) => item.$1 != null || item.$2 != null).toList();
  }
}

/// « 850 Ko », « 2,4 Mo ».
String formatFileSize(int bytes) {
  if (bytes < 1024 * 1024) return '${(bytes / 1024).ceil()} Ko';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} Mo';
}

class CoursesPage extends ConsumerStatefulWidget {
  const CoursesPage({super.key});

  @override
  ConsumerState<CoursesPage> createState() => _CoursesPageState();
}

class _CoursesPageState extends ConsumerState<CoursesPage> {
  /// Categorie choisie dans les puces ; `null` : toutes.
  String? _category;

  @override
  Widget build(BuildContext context) {
    final churchId = ref.watch(membershipProvider.select((profile) => profile.churchId));
    return Scaffold(
      body: Column(
        children: [
          const DetailTopBar(title: 'Formation biblique'),
          Expanded(
            child: churchId == null
                ? const EmptyState(icon: Icons.church_outlined, title: 'Choisissez une église dans votre profil')
                : ref.watch(_catalogProvider).when(
                    loading: () => const LoadingState(),
                    error: (error, _) => ErrorState(error: error, onRetry: () => ref.invalidate(_catalogProvider)),
                    data: (courses) {
                      if (courses.isEmpty) {
                        return const EmptyState(icon: Icons.menu_book_outlined, title: 'Aucune formation disponible');
                      }
                      // Puces construites a partir des categories presentes.
                      final categories = <String, String>{
                        for (final course in courses)
                          ?course.categoryId: course.categoryName ?? 'Catégorie',
                      };
                      final selected = categories.containsKey(_category) ? _category : null;
                      final visible = selected == null
                          ? courses
                          : courses.where((course) => course.categoryId == selected).toList();
                      return ListView(
                        key: ValueKey(churchId),
                        padding: const EdgeInsets.all(20),
                        children: [
                          if (categories.length > 1) ...[
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ChoiceChip(
                                  label: const Text('Toutes'),
                                  selected: selected == null,
                                  onSelected: (_) => setState(() => _category = null),
                                ),
                                for (final MapEntry(key: id, value: name) in categories.entries)
                                  ChoiceChip(
                                    label: Text(name),
                                    selected: selected == id,
                                    onSelected: (_) => setState(() => _category = id),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),
                          ],
                          for (final course in visible) ...[
                            _CourseCard(course: course),
                            const SizedBox(height: 12),
                          ],
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    final details = [course.trainer, course.level, course.duration].whereType<String>().join(' · ');
    return AppCard(
      onTap: () => context.push(AppRoutes.course(course.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (course.coverUrl != null)
            AspectRatio(aspectRatio: 16 / 9, child: CoverImage(url: course.coverUrl)),
          ListTile(
            leading: course.coverUrl == null ? const Icon(Icons.menu_book_outlined) : null,
            title: Text(course.title),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (course.categoryName case final category?) Text(category),
                if (course.description case final description?)
                  Text(description, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (details.isNotEmpty) Text(details),
              ],
            ),
            trailing: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

class CourseDetailPage extends ConsumerWidget {
  const CourseDetailPage({required this.id, super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = _courseProvider(id);
    return Scaffold(
      body: Column(
        children: [
          const DetailTopBar(title: 'Formation biblique'),
          Expanded(
            child: ref.watch(provider).when(
              loading: () => const LoadingState(),
              error: (error, _) => ErrorState(error: error, onRetry: () => ref.invalidate(provider)),
              data: (course) => ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  if (course.coverUrl != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: AspectRatio(aspectRatio: 16 / 9, child: CoverImage(url: course.coverUrl)),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (course.categoryName case final category?) Text(category),
                  Text(course.title, style: Theme.of(context).textTheme.headlineSmall),
                  if (course.description case final description?)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(description),
                    ),
                  if (course.trainer case final trainer?) Text('Formateur · $trainer'),
                  if (course.level case final level?) Text('Niveau · $level'),
                  if (course.duration case final duration?) Text('Durée · $duration'),
                  if (course.objectives case final objectives?)
                    _TextSection(title: 'Objectifs', text: objectives),
                  if (course.requirements case final requirements?)
                    _TextSection(title: 'Conditions de participation', text: requirements),
                  const SizedBox(height: 16),
                  AppCard(
                    child: ExpansionTile(
                      title: const Text('Programme'),
                      children: [
                        if (course.program.isEmpty) const ListTile(title: Text('Aucun programme publié')),
                        for (final (title, description) in course.program)
                          ListTile(
                            title: Text(title ?? description!),
                            subtitle: title == null || description == null ? null : Text(description),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    child: ExpansionTile(
                      title: const Text('Supports de cours'),
                      children: [
                        if (course.documents.isEmpty) const ListTile(title: Text('Aucun support publié')),
                        for (final document in course.documents)
                          ListTile(
                            leading: const Icon(Icons.picture_as_pdf_outlined),
                            title: Text(document.title),
                            subtitle: document.fileSize == null
                                ? null
                                : Text('PDF · ${formatFileSize(document.fileSize!)}'),
                            trailing: const Icon(Icons.open_in_new),
                            onTap: () => openExternal(context, () => ExternalActions.web(document.url)),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const SectionHeader('Sessions'),
                  AppCard(
                    child: Column(
                      children: withDividers([
                        if (course.sessions.isEmpty) const ListTile(title: Text('Aucune session publiée')),
                        for (final event in course.sessions)
                          ListTile(
                            leading: DateBadge(event.startAt, size: 44),
                            title: Text(event.title),
                            subtitle: event.startAt == null ? null : Text(event.when),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push(AppRoutes.event(event.id)),
                          ),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TextSection extends StatelessWidget {
  const _TextSection({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(text),
      ],
    ),
  );
}

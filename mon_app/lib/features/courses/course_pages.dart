import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/app_shell.dart';
import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../core/network/api_client.dart';
import '../../core/network/json.dart';
import '../../core/network/paged.dart';
import '../../core/presentation/cover_image.dart';
import '../../core/presentation/external_actions.dart';
import '../../core/presentation/refreshable_scroll_view.dart';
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
    if (raw is String && raw.contains('\t')) return _programTable(raw);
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

  /// Programme colle depuis un tableur : colonnes separees par des
  /// tabulations, souvent sous une ligne d'en-tete (« Séance | Enseignement »).
  /// La ligne « 01 | Introduction » devient (« Séance 01 », « Introduction »).
  static List<(String?, String?)> _programTable(String raw) {
    final rows = [
      for (final line in raw.split('\n'))
        [
          for (final cell in line.split('\t'))
            if (plainText(cell) case final text when text.isNotEmpty) text,
        ],
    ].where((row) => row.isNotEmpty).toList();
    // En-tete : une premiere ligne sans numero, suivie d'une ligne numerotee.
    final digit = RegExp(r'\d');
    final header = rows.length > 1 &&
            !rows[0].first.contains(digit) &&
            rows[1].first.contains(digit)
        ? rows.removeAt(0)
        : null;
    return [
      for (final row in rows)
        if (row.length == 1)
          (null, row.first)
        else
          (header == null ? row.first : '${header.first} ${row.first}', row.skip(1).join(' · ')),
    ];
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
      bottomNavigationBar: const AppBottomNavigationBar(currentIndex: 3),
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
      bottomNavigationBar: const AppBottomNavigationBar(currentIndex: 3),
      body: RefreshableScrollView(
        onRefresh: () => ref.refresh(provider.future),
        slivers: [
          const SliverToBoxAdapter(child: DetailTopBar(title: 'Formation biblique')),
          ...ref.watch(provider).when(
            loading: () => const [
              SliverFillRemaining(hasScrollBody: false, child: LoadingState()),
            ],
            error: (error, _) => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: ErrorState(error: error, onRetry: () => ref.invalidate(provider)),
              ),
            ],
            data: (course) => [_CourseDetail(course: course)],
          ),
        ],
      ),
    );
  }
}

/// Le contenu de la fiche, dans la typographie des fiches actualite et
/// evenement.
class _CourseDetail extends StatelessWidget {
  const _CourseDetail({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    final infos = [
      if (course.trainer case final trainer?)
        InfoRow(icon: AppIcons.person, label: 'Formateur', value: trainer),
      if (course.level case final level?)
        InfoRow(icon: LucideIcons.graduationCap, label: 'Niveau', value: level),
      if (course.duration case final duration?)
        InfoRow(icon: AppIcons.clock, label: 'Durée', value: duration),
    ];
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 48),
      sliver: SliverList.list(
        children: [
          if (course.coverUrl != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              child: AspectRatio(aspectRatio: 16 / 9, child: CoverImage(url: course.coverUrl)),
            ),
            const SizedBox(height: 20),
          ],
          if (course.categoryName case final category?) ...[
            Align(alignment: Alignment.centerLeft, child: Pill(label: category)),
            const SizedBox(height: 14),
          ],
          Text(course.title, style: _titleStyle),
          if (course.description case final description?) ...[
            const SizedBox(height: 14),
            Text(description, style: _bodyStyle),
          ],
          if (infos.isNotEmpty) ...[
            const SizedBox(height: 20),
            AppCard(child: Column(children: withDividers(infos, indent: 70))),
          ],
          if (course.objectives case final objectives?)
            _TextSection(title: 'Objectifs', text: objectives),
          if (course.requirements case final requirements?)
            _TextSection(title: 'Conditions de participation', text: requirements),
          const SizedBox(height: 28),
          AppCard(
            child: ExpansionTile(
              title: const Text('Programme', style: _cardTitleStyle),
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
              title: const Text('Supports de cours', style: _cardTitleStyle),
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
    );
  }
}

/// Titre de fiche, comme les actualites et les evenements.
const _titleStyle = TextStyle(
  fontSize: 26,
  fontWeight: FontWeight.w800,
  letterSpacing: -0.6,
  height: 1.2,
);

/// Texte courant des fiches.
const _bodyStyle = TextStyle(fontSize: 15.5, color: AppColors.body, height: 1.65);

const _cardTitleStyle = TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700);

class _TextSection extends StatelessWidget {
  const _TextSection({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title),
        Text(text, style: _bodyStyle),
      ],
    ),
  );
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';

Future<List<T>> fetchAllPages<T>(
  Future<ApiResponse> Function(int page) fetch,
  T Function(Map<String, dynamic> json) parse,
) async {
  final items = <T>[];
  var page = 1;
  while (true) {
    final response = await fetch(page);
    items.addAll(response.items.map(parse));
    if (page >= response.lastPage) return items;
    page++;
  }
}

/// Une liste paginee de l'API (`meta.page` / `meta.last_page`).
class PagedList<T> {
  const PagedList({this.items = const [], this.page = 0, this.lastPage = 1});

  final List<T> items;
  final int page;
  final int lastPage;

  bool get hasMore => page < lastPage;
}

/// Charge la page 1, puis les suivantes avec [loadMore] (« Charger plus »).
abstract class PagedNotifier<T> extends AsyncNotifier<PagedList<T>> {
  static const perPage = 15;

  /// Chemin de l'API (`/verses`, `/meditations`…).
  String get path;

  T parse(Map<String, dynamic> json);

  Future<PagedList<T>> _fetch(int page, List<T> before) async {
    final response = await ref
        .read(apiClientProvider)
        .get(path, query: {'page': '$page', 'per_page': '$perPage'});
    return PagedList(
      items: [...before, ...response.items.map(parse)],
      page: page,
      lastPage: response.lastPage,
    );
  }

  @override
  Future<PagedList<T>> build() => _fetch(1, const []);

  bool _loading = false;

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || _loading) return;
    _loading = true;
    try {
      state = AsyncData(await _fetch(current.page + 1, current.items));
    } catch (_) {
      // La liste deja chargee reste affichee ; on pourra reessayer.
    } finally {
      _loading = false;
    }
  }
}

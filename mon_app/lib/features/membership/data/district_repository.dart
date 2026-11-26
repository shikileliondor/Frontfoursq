import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';

class District {
  const District({required this.id, required this.name, this.churchesCount});

  final String id;
  final String name;
  final int? churchesCount;
}

final districtsProvider = FutureProvider<List<District>>((ref) async {
  final response = await ref
      .watch(apiClientProvider)
      .get('/districts', query: const {'per_page': '50'});
  final districts =
      response.items
          .map(
            (json) => District(
              id: readString(json, ['id']) ?? '',
              name: readString(json, ['name']) ?? 'District',
              churchesCount: json['churches_count'] is int
                  ? json['churches_count'] as int
                  : null,
            ),
          )
          .where((district) => district.id.isNotEmpty)
          .toList()
        ..sort((a, b) => a.name.compareTo(b.name));
  return districts;
});

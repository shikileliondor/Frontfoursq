import 'package:flutter_riverpod/flutter_riverpod.dart';

final offlineStatusProvider =
    NotifierProvider<OfflineStatusController, OfflineStatus>(
      OfflineStatusController.new,
    );

class OfflineStatus {
  const OfflineStatus({this.isOffline = false, this.cachedAt});

  final bool isOffline;
  final DateTime? cachedAt;
}

class OfflineStatusController extends Notifier<OfflineStatus> {
  @override
  OfflineStatus build() => const OfflineStatus();

  void reportOnline() {
    if (state.isOffline) state = const OfflineStatus();
  }

  void reportCached(DateTime savedAt) {
    state = OfflineStatus(isOffline: true, cachedAt: savedAt);
  }
}

import 'package:flutter/foundation.dart';

import 'api.dart';

class AppState extends ChangeNotifier {
  UserProfile? profile;
  RecordList? records;
  EventList? events;
  MobileTuition? tuition;
  bool loaded = false;
  String? loadError;
  String? recordsError;
  Future<void>? _loading;
  bool get recordsLoaded => records != null || recordsError != null;
  bool get hasViolationData => records?.records?.isNotEmpty ?? false;
  bool get studentIdConfirmed => records?.studentIdConfirmed ?? false;
  MobileRecord? get firstViolation {
    final items = records?.records;
    return items == null || items.isEmpty ? null : items.first;
  }

  Future<void> load() async {
    if (loaded) return;

    await reload();
  }

  Future<void> reload() => _loading ??= _loadData().whenComplete(() {
    _loading = null;
  });

  Future<bool> refreshRecords() async {
    final result = await api.records();
    recordsError = result.ok
        ? null
        : result.error ?? 'Unable to load violation records.';
    if (result.ok) records = result;
    notifyListeners();
    return result.ok;
  }

  Future<void> _loadData() async {
    loadError = null;
    final profileResult = await api.profile();
    if (!profileResult.ok) {
      loadError = profileResult.error ?? 'Unable to load profile.';
      recordsError = loadError;
      loaded = true;
      notifyListeners();
      return;
    }
    profile = profileResult;
    await refreshRecords();

    final eventsFuture = api.events();
    final tuitionFuture = api.tuition();

    final eventsResult = await eventsFuture;
    if (eventsResult.ok) {
      events = eventsResult;
    }

    tuition = await tuitionFuture;

    loaded = true;
    notifyListeners();
  }

  void update() => notifyListeners();
}

import 'package:flutter/foundation.dart';

import 'api.dart';

class AppState extends ChangeNotifier {
  UserProfile? profile;
  RecordList? records;
  EventList? events;
  MobileTuition? tuition;
  bool loaded = false;
  String? loadError;

  Future<void> load() async {
    if (loaded) return;

    final profileResult = await api.profile();
    if (!profileResult.ok) {
      loadError = profileResult.error ?? 'Unable to load profile.';
      loaded = true;
      notifyListeners();
      return;
    }
    profile = profileResult;
    final recordsResult = await api.records();
    if (recordsResult.ok) {
      records = recordsResult;
    }

    final eventsResult = await api.events();
    if (eventsResult.ok) {
      events = eventsResult;
    }

    tuition = await api.tuition();

    loaded = true;
    notifyListeners();
  }

  void update() => notifyListeners();
}

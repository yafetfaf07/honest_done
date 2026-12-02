import 'package:flutter/foundation.dart';

import '../api/api_exception.dart';
import '../api/api_service.dart';
import '../models/models.dart';
import 'load_state.dart';

class InsightsProvider extends ChangeNotifier {
  InsightsProvider({required this.api});

  final ApiService api;

  LoadState _state = LoadState.idle;
  WeeklyInsights? _weekly;
  String? _error;

  LoadState get state => _state;
  WeeklyInsights? get weekly => _weekly;
  String? get error => _error;
  bool get isInitialLoad => _state == LoadState.loading && _weekly == null;

  Future<void> load({bool force = false}) async {
    if (_state == LoadState.loading && !force) return;
    _state = LoadState.loading;
    _error = null;
    notifyListeners();

    try {
      _weekly = await api.weeklyInsights();
      _state = LoadState.ready;
    } on ApiException catch (e) {
      _error = e.message;
      _state = LoadState.failed;
    }
    notifyListeners();
  }

  Future<void> refresh() => load(force: true);
}

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'run_metrics.dart';

class RunDraftStore {
  RunDraftStore(this._preferences);
  static const _key = 'activeRunDraft';
  final SharedPreferencesAsync _preferences;
  Future<void> _queue = Future.value();

  Future<RunSummary?> load() async {
    final value = await _preferences.getString(_key);
    return value == null ? null : RunSummary.fromJson(jsonDecode(value));
  }

  Future<void> write(RunSummary run) =>
      _enqueue(() => _preferences.setString(_key, jsonEncode(run.toJson())));

  Future<void> clear(DateTime date) => _enqueue(() async {
    final existing = await load();
    if (existing?.date == date) await _preferences.remove(_key);
  });

  Future<void> _enqueue(Future<void> Function() action) {
    final task = _queue.then((_) => action());
    _queue = task.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return task;
  }
}

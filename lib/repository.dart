import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// データの保存先を差し替えるためのアダプタ。
/// モック：LocalRepository（端末内に保存。実際のサーバーには接続しない）
/// 本番：APPBOX・本番サーバー向けの実装に差し替える。画面とロジックは変えない。
abstract class StateRepository {
  Future<AppState?> load();
  Future<void> save(AppState s);
  Future<void> clear();
}

class LocalRepository implements StateRepository {
  static const _key = 'mikiri-state-v1';

  @override
  Future<AppState?> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_key);
      if (raw == null) return null;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      if (j['v'] != AppState.version) return null;
      return AppState.fromJson(j);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(AppState s) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, jsonEncode(s.toJson()));
    } catch (_) {}
  }

  @override
  Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
  }
}

/// テスト用：保存しない
class MemoryRepository implements StateRepository {
  AppState? last;
  @override
  Future<AppState?> load() async => last;
  @override
  Future<void> save(AppState s) async => last = s;
  @override
  Future<void> clear() async => last = null;
}

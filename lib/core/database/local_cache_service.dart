import 'package:hive_ce_flutter/hive_flutter.dart';

/// Local cache backed by Hive CE for offline-aware module configs and
/// resident preferences.
class LocalCacheService {
  static const String _boxName = 'society_box_cache';

  Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox<dynamic>(_boxName);
  }

  Box<dynamic> get _box => Hive.box<dynamic>(_boxName);

  Future<void> put(String key, dynamic value) async {
    if (!Hive.isBoxOpen(_boxName)) return;
    await _box.put(key, value);
  }

  T? get<T>(String key) {
    if (!Hive.isBoxOpen(_boxName)) return null;
    final val = _box.get(key);
    if (val is T) return val;
    return null;
  }

  Future<void> delete(String key) async {
    if (!Hive.isBoxOpen(_boxName)) return;
    await _box.delete(key);
  }
}

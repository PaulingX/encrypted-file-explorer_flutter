import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../models/models.dart';
import '../services/services.dart';

/// 应用状态管理
class AppState extends ChangeNotifier {
  AppConfig _config = AppConfig();
  bool _isInitialized = false;

  AppConfig get config => _config;
  bool get isInitialized => _isInitialized;

  /// 初始化应用状态
  Future<void> initialize() async {
    try {
      // 初始化数据库
      await DatabaseService.database;

      // 初始化缩略图服务
      await ThumbnailService.initialize();

      // 加载配置
      await _loadConfig();

      _isInitialized = true;
      notifyListeners();
    } catch (e) {
      debugPrint('应用状态初始化失败: $e');
    }
  }

  /// 加载配置
  Future<void> _loadConfig() async {
    try {
      final db = await DatabaseService.database;
      final results = await db.query('app_config');

      final configMap = <String, dynamic>{};
      for (final row in results) {
        configMap[row['key'] as String] = row['value'];
      }

      if (configMap.isNotEmpty) {
        _config = AppConfig.fromMap(configMap);
      }
    } catch (e) {
      debugPrint('加载配置失败: $e');
    }
  }

  /// 保存配置
  Future<void> saveConfig() async {
    try {
      final db = await DatabaseService.database;
      final configMap = _config.toMap();

      for (final entry in configMap.entries) {
        await db.insert(
          'app_config',
          {
            'key': entry.key,
            'value': entry.value.toString(),
            'updated_at': DateTime.now().millisecondsSinceEpoch,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    } catch (e) {
      debugPrint('保存配置失败: $e');
    }
  }

  /// 更新配置
  void updateConfig(AppConfig newConfig) {
    _config = newConfig;
    notifyListeners();
    saveConfig();
  }

  /// 添加最近路径
  void addRecentPath(String path) {
    final newConfig = _config.addRecentPath(path);
    updateConfig(newConfig);
  }
}

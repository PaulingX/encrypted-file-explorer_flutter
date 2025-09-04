/// 应用配置模型
class AppConfig {
  final String language;
  final String theme;
  final bool enableLogging;
  final int maxConcurrentOperations;
  final int bufferSize;
  final bool autoGenerateThumbnails;
  final List<String> recentPaths;
  final Map<String, String> savedPasswords; // 注意：实际应用中密码应该安全存储

  AppConfig({
    this.language = 'zh-CN',
    this.theme = 'system',
    this.enableLogging = true,
    this.maxConcurrentOperations = 4,
    this.bufferSize = 65536, // 64KB
    this.autoGenerateThumbnails = true,
    this.recentPaths = const [],
    this.savedPasswords = const {},
  });

  /// 创建配置副本
  AppConfig copyWith({
    String? language,
    String? theme,
    bool? enableLogging,
    int? maxConcurrentOperations,
    int? bufferSize,
    bool? autoGenerateThumbnails,
    List<String>? recentPaths,
    Map<String, String>? savedPasswords,
  }) {
    return AppConfig(
      language: language ?? this.language,
      theme: theme ?? this.theme,
      enableLogging: enableLogging ?? this.enableLogging,
      maxConcurrentOperations:
          maxConcurrentOperations ?? this.maxConcurrentOperations,
      bufferSize: bufferSize ?? this.bufferSize,
      autoGenerateThumbnails:
          autoGenerateThumbnails ?? this.autoGenerateThumbnails,
      recentPaths: recentPaths ?? List.from(this.recentPaths),
      savedPasswords: savedPasswords ?? Map.from(this.savedPasswords),
    );
  }

  /// 添加最近路径
  AppConfig addRecentPath(String path) {
    final newPaths = List<String>.from(recentPaths);
    newPaths.remove(path); // 移除已存在的路径
    newPaths.insert(0, path); // 插入到开头

    // 保持最多10个最近路径
    if (newPaths.length > 10) {
      newPaths.removeRange(10, newPaths.length);
    }

    return copyWith(recentPaths: newPaths);
  }

  /// 转换为Map
  Map<String, dynamic> toMap() {
    return {
      'language': language,
      'theme': theme,
      'enableLogging': enableLogging,
      'maxConcurrentOperations': maxConcurrentOperations,
      'bufferSize': bufferSize,
      'autoGenerateThumbnails': autoGenerateThumbnails,
      'recentPaths': recentPaths,
      'savedPasswords': savedPasswords,
    };
  }

  /// 从Map创建配置
  factory AppConfig.fromMap(Map<String, dynamic> map) {
    return AppConfig(
      language: map['language'] ?? 'zh-CN',
      theme: map['theme'] ?? 'system',
      enableLogging: map['enableLogging'] ?? true,
      maxConcurrentOperations: map['maxConcurrentOperations'] ?? 4,
      bufferSize: map['bufferSize'] ?? 65536,
      autoGenerateThumbnails: map['autoGenerateThumbnails'] ?? true,
      recentPaths: List<String>.from(map['recentPaths'] ?? []),
      savedPasswords: Map<String, String>.from(map['savedPasswords'] ?? {}),
    );
  }

  @override
  String toString() {
    return 'AppConfig{language: $language, theme: $theme, enableLogging: $enableLogging}';
  }
}

/// 操作日志模型
class OperationLog {
  final int? id;
  final DateTime timestamp;
  final String operation;
  final String sourcePath;
  final String? targetPath;
  final String status;
  final String? error;
  final Map<String, dynamic>? details;

  OperationLog({
    this.id,
    required this.timestamp,
    required this.operation,
    required this.sourcePath,
    this.targetPath,
    required this.status,
    this.error,
    this.details,
  });

  /// 转换为Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'operation': operation,
      'sourcePath': sourcePath,
      'targetPath': targetPath,
      'status': status,
      'error': error,
      'details': details?.toString(),
    };
  }

  /// 从Map创建日志
  factory OperationLog.fromMap(Map<String, dynamic> map) {
    return OperationLog(
      id: map['id'],
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp']),
      operation: map['operation'],
      sourcePath: map['sourcePath'],
      targetPath: map['targetPath'],
      status: map['status'],
      error: map['error'],
      details: map['details'] != null ? {'raw': map['details']} : null,
    );
  }

  /// 获取格式化的时间戳
  String get formattedTimestamp {
    return '${timestamp.year}-${timestamp.month.toString().padLeft(2, '0')}-'
        '${timestamp.day.toString().padLeft(2, '0')} '
        '${timestamp.hour.toString().padLeft(2, '0')}:'
        '${timestamp.minute.toString().padLeft(2, '0')}:'
        '${timestamp.second.toString().padLeft(2, '0')}';
  }

  @override
  String toString() {
    return 'OperationLog{operation: $operation, sourcePath: $sourcePath, status: $status}';
  }
}

import 'dart:io';

/// 文件复制操作配置
class CopyOperation {
  final String sourcePath;
  final String targetPath;
  final bool encryptFiles;
  final bool decryptFiles;
  final bool encryptDirectories;
  final bool decryptDirectories;
  final String? password;
  final bool replaceExisting;
  final bool skipOnError;
  
  CopyOperation({
    required this.sourcePath,
    required this.targetPath,
    this.encryptFiles = false,
    this.decryptFiles = false,
    this.encryptDirectories = false,
    this.decryptDirectories = false,
    this.password,
    this.replaceExisting = false,
    this.skipOnError = false,
  });
  
  /// 验证操作配置
  bool get isValid {
    if (sourcePath.isEmpty || targetPath.isEmpty) return false;
    if (!Directory(sourcePath).existsSync()) return false;
    if ((encryptFiles || encryptDirectories || decryptFiles || decryptDirectories) && 
        (password == null || password!.isEmpty)) {
      return false;
    }
    return true;
  }
  
  /// 是否进行加密操作
  bool get hasEncryption => encryptFiles || encryptDirectories;
  
  /// 是否进行解密操作
  bool get hasDecryption => decryptFiles || decryptDirectories;
  
  /// 复制到Map
  Map<String, dynamic> toMap() {
    return {
      'sourcePath': sourcePath,
      'targetPath': targetPath,
      'encryptFiles': encryptFiles,
      'decryptFiles': decryptFiles,
      'encryptDirectories': encryptDirectories,
      'decryptDirectories': decryptDirectories,
      'password': password,
      'replaceExisting': replaceExisting,
      'skipOnError': skipOnError,
    };
  }
  
  /// 从Map创建
  factory CopyOperation.fromMap(Map<String, dynamic> map) {
    return CopyOperation(
      sourcePath: map['sourcePath'] ?? '',
      targetPath: map['targetPath'] ?? '',
      encryptFiles: map['encryptFiles'] ?? false,
      decryptFiles: map['decryptFiles'] ?? false,
      encryptDirectories: map['encryptDirectories'] ?? false,
      decryptDirectories: map['decryptDirectories'] ?? false,
      password: map['password'],
      replaceExisting: map['replaceExisting'] ?? false,
      skipOnError: map['skipOnError'] ?? false,
    );
  }
  
  @override
  String toString() {
    return 'CopyOperation{sourcePath: $sourcePath, targetPath: $targetPath, '
           'encryptFiles: $encryptFiles, decryptFiles: $decryptFiles}';
  }
}

/// 文件复制进度信息
class CopyProgress {
  final String currentFile;
  final int totalFiles;
  final int processedFiles;
  final int totalBytes;
  final int processedBytes;
  final DateTime startTime;
  final String status;
  final String? error;
  
  CopyProgress({
    required this.currentFile,
    required this.totalFiles,
    required this.processedFiles,
    required this.totalBytes,
    required this.processedBytes,
    required this.startTime,
    required this.status,
    this.error,
  });
  
  /// 获取文件进度百分比
  double get fileProgress {
    if (totalFiles == 0) return 0.0;
    return (processedFiles / totalFiles) * 100.0;
  }
  
  /// 获取字节进度百分比
  double get byteProgress {
    if (totalBytes == 0) return 0.0;
    return (processedBytes / totalBytes) * 100.0;
  }
  
  /// 获取整体进度百分比
  double get overallProgress => (fileProgress + byteProgress) / 2.0;
  
  /// 获取已用时间
  Duration get elapsedTime => DateTime.now().difference(startTime);
  
  /// 估算剩余时间
  Duration? get estimatedRemainingTime {
    if (overallProgress <= 0) return null;
    
    final elapsedMilliseconds = elapsedTime.inMilliseconds;
    final totalEstimatedMilliseconds = (elapsedMilliseconds * 100) ~/ overallProgress;
    final remainingMilliseconds = totalEstimatedMilliseconds - elapsedMilliseconds;
    
    return Duration(milliseconds: remainingMilliseconds);
  }
  
  /// 获取传输速度（字节/秒）
  double get transferSpeed {
    final elapsedSeconds = elapsedTime.inSeconds;
    if (elapsedSeconds <= 0) return 0.0;
    return processedBytes / elapsedSeconds;
  }
  
  /// 获取格式化的传输速度
  String get formattedTransferSpeed {
    const units = ['B/s', 'KB/s', 'MB/s', 'GB/s'];
    double speed = transferSpeed;
    int unitIndex = 0;
    
    while (speed >= 1024 && unitIndex < units.length - 1) {
      speed /= 1024;
      unitIndex++;
    }
    
    return '${speed.toStringAsFixed(1)} ${units[unitIndex]}';
  }
  
  /// 复制进度信息
  CopyProgress copyWith({
    String? currentFile,
    int? totalFiles,
    int? processedFiles,
    int? totalBytes,
    int? processedBytes,
    DateTime? startTime,
    String? status,
    String? error,
  }) {
    return CopyProgress(
      currentFile: currentFile ?? this.currentFile,
      totalFiles: totalFiles ?? this.totalFiles,
      processedFiles: processedFiles ?? this.processedFiles,
      totalBytes: totalBytes ?? this.totalBytes,
      processedBytes: processedBytes ?? this.processedBytes,
      startTime: startTime ?? this.startTime,
      status: status ?? this.status,
      error: error ?? this.error,
    );
  }
  
  @override
  String toString() {
    return 'CopyProgress{currentFile: $currentFile, progress: ${overallProgress.toStringAsFixed(1)}%, '
           'status: $status, error: $error}';
  }
}
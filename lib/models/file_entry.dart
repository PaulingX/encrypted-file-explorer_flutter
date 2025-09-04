import 'dart:io';

/// 文件入口模型，用于表示文件系统中的文件或目录
class FileEntry {
  final String name;
  final String path;
  final bool isDirectory;
  final int? size;
  final DateTime? lastModified;
  final bool isEncrypted;
  final String? originalName; // 解密后的原始名称
  
  FileEntry({
    required this.name,
    required this.path,
    required this.isDirectory,
    this.size,
    this.lastModified,
    this.isEncrypted = false,
    this.originalName,
  });
  
  /// 从文件系统实体创建FileEntry
  factory FileEntry.fromFileSystemEntity(FileSystemEntity entity, {bool isEncrypted = false, String? originalName}) {
    final stat = entity.statSync();
    return FileEntry(
      name: entity.uri.pathSegments.last,
      path: entity.path,
      isDirectory: entity is Directory,
      size: entity is File ? stat.size : null,
      lastModified: stat.modified,
      isEncrypted: isEncrypted,
      originalName: originalName,
    );
  }
  
  /// 获取显示名称（优先使用原始名称，如果没有则使用文件名）
  String get displayName => originalName ?? name;
  
  /// 获取文件扩展名
  String get extension {
    final displayNameToUse = displayName;
    final lastDotIndex = displayNameToUse.lastIndexOf('.');
    if (lastDotIndex == -1) return '';
    return displayNameToUse.substring(lastDotIndex + 1).toLowerCase();
  }
  
  /// 判断是否为图片文件
  bool get isImage {
    const imageExtensions = ['jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp', 'svg'];
    return imageExtensions.contains(extension);
  }
  
  /// 获取格式化的文件大小
  String get formattedSize {
    if (size == null) return '';
    
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    double fileSize = size!.toDouble();
    int unitIndex = 0;
    
    while (fileSize >= 1024 && unitIndex < units.length - 1) {
      fileSize /= 1024;
      unitIndex++;
    }
    
    return '${fileSize.toStringAsFixed(unitIndex == 0 ? 0 : 1)} ${units[unitIndex]}';
  }
  
  /// 转换为Map（用于存储到数据库）
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'path': path,
      'isDirectory': isDirectory ? 1 : 0,
      'size': size,
      'lastModified': lastModified?.millisecondsSinceEpoch,
      'isEncrypted': isEncrypted ? 1 : 0,
      'originalName': originalName,
    };
  }
  
  /// 从Map创建FileEntry（用于从数据库加载）
  factory FileEntry.fromMap(Map<String, dynamic> map) {
    return FileEntry(
      name: map['name'],
      path: map['path'],
      isDirectory: map['isDirectory'] == 1,
      size: map['size'],
      lastModified: map['lastModified'] != null 
          ? DateTime.fromMillisecondsSinceEpoch(map['lastModified'])
          : null,
      isEncrypted: map['isEncrypted'] == 1,
      originalName: map['originalName'],
    );
  }
  
  @override
  String toString() {
    return 'FileEntry{name: $name, path: $path, isDirectory: $isDirectory, size: $size}';
  }
  
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FileEntry &&
          runtimeType == other.runtimeType &&
          path == other.path;
  
  @override
  int get hashCode => path.hashCode;
}
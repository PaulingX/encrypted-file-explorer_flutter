import 'dart:io';

import 'package:logging/logging.dart';
import 'package:path/path.dart' as path;

import '../models/models.dart';
import 'encryption_service.dart';

/// 文件操作服务
class FileOperationService {
  static final Logger _logger = Logger('FileOperationService');
  static const int _defaultBufferSize = 65536; // 64KB
  static const int _largeFileThreshold = 104857600; // 100MB
  static const int _largeFileBufferSize = 1048576; // 1MB

  /// 复制文件或目录
  static Future<void> copyFileOrDirectory({
    required CopyOperation operation,
    required Function(CopyProgress) onProgress,
    required Function(String) onError,
  }) async {
    try {
      _logger
          .info('开始复制操作: ${operation.sourcePath} -> ${operation.targetPath}');

      final sourceEntity = FileSystemEntity.typeSync(operation.sourcePath);
      if (sourceEntity == FileSystemEntityType.notFound) {
        throw Exception('源路径不存在: ${operation.sourcePath}');
      }

      // 计算总文件数和大小
      final analysisResult = await _analyzeDirectory(operation.sourcePath);

      final progress = CopyProgress(
        currentFile: '',
        totalFiles: analysisResult['fileCount'] ?? 0,
        processedFiles: 0,
        totalBytes: analysisResult['totalSize'] ?? 0,
        processedBytes: 0,
        startTime: DateTime.now(),
        status: '准备中...',
      );

      onProgress(progress);

      if (sourceEntity == FileSystemEntityType.directory) {
        await _copyDirectory(
          operation,
          Directory(operation.sourcePath),
          Directory(operation.targetPath),
          progress,
          onProgress,
          onError,
        );
      } else {
        await _copyFile(
          operation,
          File(operation.sourcePath),
          File(path.join(
              operation.targetPath, path.basename(operation.sourcePath))),
          progress,
          onProgress,
          onError,
        );
      }

      _logger.info('复制操作完成');
    } catch (e) {
      _logger.severe('复制操作失败: $e');
      onError(e.toString());
    }
  }

  /// 分析目录结构，计算文件数量和总大小
  static Future<Map<String, int>> _analyzeDirectory(String dirPath) async {
    int fileCount = 0;
    int totalSize = 0;

    await for (final entity in Directory(dirPath).list(recursive: true)) {
      if (entity is File) {
        fileCount++;
        try {
          final stat = await entity.stat();
          totalSize += stat.size;
        } catch (e) {
          _logger.warning('无法获取文件大小: ${entity.path}, 错误: $e');
        }
      }
    }

    return {'fileCount': fileCount, 'totalSize': totalSize};
  }

  /// 复制目录
  static Future<void> _copyDirectory(
    CopyOperation operation,
    Directory sourceDir,
    Directory targetDir,
    CopyProgress progress,
    Function(CopyProgress) onProgress,
    Function(String) onError,
  ) async {
    // 创建目标目录
    String targetDirName = path.basename(sourceDir.path);

    // 如果需要加密目录名
    if (operation.encryptDirectories && operation.password != null) {
      try {
        targetDirName = EncryptionService.encryptFileName(
            targetDirName, operation.password!);
      } catch (e) {
        _logger.warning('目录名加密失败: $e');
        onError('目录名加密失败: $e');
        return;
      }
    }

    // 如果需要解密目录名
    if (operation.decryptDirectories &&
        operation.password != null &&
        EncryptionService.isEncryptedFile(targetDirName)) {
      try {
        targetDirName = EncryptionService.decryptFileName(
            targetDirName, operation.password!);
      } catch (e) {
        _logger.warning('目录名解密失败: $e');
        onError('目录名解密失败: $e');
        return;
      }
    }

    final finalTargetDir = Directory(path.join(targetDir.path, targetDirName));

    if (!await finalTargetDir.exists()) {
      await finalTargetDir.create(recursive: true);
    }

    // 遍历源目录中的所有文件和子目录
    await for (final entity in sourceDir.list()) {
      if (entity is File) {
        final targetFile =
            File(path.join(finalTargetDir.path, path.basename(entity.path)));
        await _copyFile(
            operation, entity, targetFile, progress, onProgress, onError);
      } else if (entity is Directory) {
        await _copyDirectory(
            operation, entity, finalTargetDir, progress, onProgress, onError);
      }
    }
  }

  /// 复制单个文件
  static Future<void> _copyFile(
    CopyOperation operation,
    File sourceFile,
    File targetFile,
    CopyProgress progress,
    Function(CopyProgress) onProgress,
    Function(String) onError,
  ) async {
    try {
      String targetFileName = path.basename(targetFile.path);
      String targetDir = path.dirname(targetFile.path);

      // 处理文件名加密/解密
      if (operation.encryptFiles && operation.password != null) {
        targetFileName = EncryptionService.encryptFileName(
            targetFileName, operation.password!);
      } else if (operation.decryptFiles &&
          operation.password != null &&
          EncryptionService.isEncryptedFile(targetFileName)) {
        try {
          targetFileName = EncryptionService.decryptFileName(
              targetFileName, operation.password!);
        } catch (e) {
          _logger.warning('文件名解密失败: ${sourceFile.path}, 错误: $e');
          if (!operation.skipOnError) {
            onError('文件名解密失败: ${sourceFile.path}');
            return;
          }
        }
      }

      final finalTargetFile = File(path.join(targetDir, targetFileName));

      // 检查目标文件是否存在
      if (await finalTargetFile.exists() && !operation.replaceExisting) {
        _logger.info('跳过已存在的文件: ${finalTargetFile.path}');
        return;
      }

      // 更新进度
      final updatedProgress = progress.copyWith(
        currentFile: sourceFile.path,
        status: '正在复制: ${path.basename(sourceFile.path)}',
      );
      onProgress(updatedProgress);

      // 确保目标目录存在
      final targetDirectory = Directory(path.dirname(finalTargetFile.path));
      if (!await targetDirectory.exists()) {
        await targetDirectory.create(recursive: true);
      }

      // 获取文件大小以选择合适的缓冲区大小
      final fileSize = await sourceFile.length();
      final bufferSize = fileSize > _largeFileThreshold
          ? _largeFileBufferSize
          : _defaultBufferSize;

      // 执行文件复制
      if (operation.encryptFiles && operation.password != null) {
        await _copyFileWithEncryption(
            sourceFile, finalTargetFile, operation.password!, bufferSize);
      } else if (operation.decryptFiles && operation.password != null) {
        await _copyFileWithDecryption(
            sourceFile, finalTargetFile, operation.password!, bufferSize);
      } else {
        await _copyFileRaw(sourceFile, finalTargetFile, bufferSize);
      }

      // 更新进度
      final newProgress = progress.copyWith(
        processedFiles: progress.processedFiles + 1,
        processedBytes: progress.processedBytes + fileSize,
      );
      onProgress(newProgress);

      _logger.fine('文件复制完成: ${sourceFile.path} -> ${finalTargetFile.path}');
    } catch (e) {
      _logger.severe('文件复制失败: ${sourceFile.path}, 错误: $e');
      if (!operation.skipOnError) {
        onError('文件复制失败: ${sourceFile.path}, 错误: $e');
      }
    }
  }

  /// 原始文件复制
  static Future<void> _copyFileRaw(
      File sourceFile, File targetFile, int bufferSize) async {
    final sourceStream = sourceFile.openRead();
    final targetSink = targetFile.openWrite();

    try {
      await sourceStream.pipe(targetSink);
    } finally {
      await targetSink.close();
    }
  }

  /// 带加密的文件复制
  static Future<void> _copyFileWithEncryption(
      File sourceFile, File targetFile, String password, int bufferSize) async {
    final sourceData = await sourceFile.readAsBytes();
    final encryptedData = EncryptionService.encryptData(sourceData, password);
    await targetFile.writeAsBytes(encryptedData);
  }

  /// 带解密的文件复制
  static Future<void> _copyFileWithDecryption(
      File sourceFile, File targetFile, String password, int bufferSize) async {
    final encryptedData = await sourceFile.readAsBytes();
    final decryptedData =
        EncryptionService.decryptData(encryptedData, password);
    await targetFile.writeAsBytes(decryptedData);
  }

  /// 获取目录下的文件列表
  static Future<List<FileEntry>> listDirectory(String dirPath,
      {String? password}) async {
    try {
      final directory = Directory(dirPath);
      if (!await directory.exists()) {
        return [];
      }

      final entries = <FileEntry>[];

      await for (final entity in directory.list()) {
        String? originalName;
        bool isEncrypted = false;

        final name = path.basename(entity.path);

        // 检查是否为加密文件/目录
        if (EncryptionService.isEncryptedFile(name)) {
          isEncrypted = true;
          if (password != null) {
            try {
              originalName = EncryptionService.decryptFileName(name, password);
            } catch (e) {
              _logger.warning('文件名解密失败: $name, 错误: $e');
              originalName = '解密失败';
            }
          }
        }

        final entry = FileEntry.fromFileSystemEntity(
          entity,
          isEncrypted: isEncrypted,
          originalName: originalName,
        );

        entries.add(entry);
      }

      // 排序：目录在前，然后按名称排序
      entries.sort((a, b) {
        if (a.isDirectory && !b.isDirectory) return -1;
        if (!a.isDirectory && b.isDirectory) return 1;
        return a.displayName
            .toLowerCase()
            .compareTo(b.displayName.toLowerCase());
      });

      return entries;
    } catch (e) {
      _logger.severe('列出目录失败: $dirPath, 错误: $e');
      return [];
    }
  }

  /// 删除文件或目录
  static Future<bool> deleteFileOrDirectory(String path) async {
    try {
      final entity = FileSystemEntity.typeSync(path);

      if (entity == FileSystemEntityType.file) {
        await File(path).delete();
      } else if (entity == FileSystemEntityType.directory) {
        await Directory(path).delete(recursive: true);
      } else {
        return false;
      }

      _logger.info('删除成功: $path');
      return true;
    } catch (e) {
      _logger.severe('删除失败: $path, 错误: $e');
      return false;
    }
  }

  /// 获取文件信息
  static Future<FileEntry?> getFileInfo(String filePath) async {
    try {
      final entity = File(filePath).existsSync()
          ? File(filePath)
          : Directory(filePath).existsSync()
              ? Directory(filePath)
              : null;

      if (entity == null) return null;

      return FileEntry.fromFileSystemEntity(entity);
    } catch (e) {
      _logger.severe('获取文件信息失败: $filePath, 错误: $e');
      return null;
    }
  }

  /// 检查路径是否存在
  static Future<bool> pathExists(String path) async {
    return FileSystemEntity.typeSync(path) != FileSystemEntityType.notFound;
  }

  /// 创建目录
  static Future<bool> createDirectory(String path) async {
    try {
      await Directory(path).create(recursive: true);
      return true;
    } catch (e) {
      _logger.severe('创建目录失败: $path, 错误: $e');
      return false;
    }
  }

  /// 计算目录大小
  static Future<int> calculateDirectorySize(String dirPath) async {
    int totalSize = 0;

    try {
      await for (final entity in Directory(dirPath).list(recursive: true)) {
        if (entity is File) {
          final stat = await entity.stat();
          totalSize += stat.size;
        }
      }
    } catch (e) {
      _logger.warning('计算目录大小失败: $dirPath, 错误: $e');
    }

    return totalSize;
  }
}

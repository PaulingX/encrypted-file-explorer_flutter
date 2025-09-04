import 'dart:io';
import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:logging/logging.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/models.dart';
import 'database_service.dart';
import 'encryption_service.dart';

/// 缩略图服务
class ThumbnailService {
  static final Logger _logger = Logger('ThumbnailService');
  static const int _thumbnailSize = 200;
  static const int _cacheExpiryDays = 30;
  static String? _thumbnailCacheDir;

  /// 支持的图片格式
  static const Set<String> _supportedFormats = {
    'jpg',
    'jpeg',
    'png',
    'gif',
    'bmp',
    'webp',
    'tiff',
    'tga'
  };

  /// 初始化缩略图服务
  static Future<void> initialize() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      _thumbnailCacheDir =
          path.join(appDir.path, 'encrypted_file_explorer', 'thumbnails');

      final cacheDir = Directory(_thumbnailCacheDir!);
      if (!await cacheDir.exists()) {
        await cacheDir.create(recursive: true);
      }

      // 清理过期缓存
      await _cleanupExpiredThumbnails();

      _logger.info('缩略图服务初始化完成: $_thumbnailCacheDir');
    } catch (e) {
      _logger.severe('缩略图服务初始化失败: $e');
    }
  }

  /// 获取文件的缩略图路径
  static Future<String?> getThumbnail(FileEntry fileEntry,
      {String? password}) async {
    try {
      if (!_isSupportedImageFile(fileEntry)) {
        return null;
      }

      // 检查缓存
      final cachedThumbnail = await _getCachedThumbnail(fileEntry);
      if (cachedThumbnail != null) {
        return cachedThumbnail;
      }

      // 生成新的缩略图
      return await _generateThumbnail(fileEntry, password: password);
    } catch (e) {
      _logger.warning('获取缩略图失败: ${fileEntry.path}, 错误: $e');
      return null;
    }
  }

  /// 检查是否为支持的图片文件
  static bool _isSupportedImageFile(FileEntry fileEntry) {
    if (fileEntry.isDirectory) return false;

    final extension = fileEntry.extension.toLowerCase();
    return _supportedFormats.contains(extension);
  }

  /// 从缓存获取缩略图
  static Future<String?> _getCachedThumbnail(FileEntry fileEntry) async {
    try {
      final db = await DatabaseService.database;
      final results = await db.query(
        'thumbnail_cache',
        where: 'file_path = ?',
        whereArgs: [fileEntry.path],
        limit: 1,
      );

      if (results.isEmpty) return null;

      final cacheEntry = results.first;
      final thumbnailPath = cacheEntry['thumbnail_path'] as String;
      final cacheCreated =
          DateTime.fromMillisecondsSinceEpoch(cacheEntry['created_at'] as int);
      final cachedFileSize = cacheEntry['file_size'] as int?;
      final cachedFileModified = cacheEntry['file_modified'] as int?;

      // 检查缓存是否过期
      final now = DateTime.now();
      if (now.difference(cacheCreated).inDays > _cacheExpiryDays) {
        await _removeCachedThumbnail(fileEntry.path);
        return null;
      }

      // 检查原文件是否发生变化
      if (fileEntry.size != cachedFileSize ||
          fileEntry.lastModified?.millisecondsSinceEpoch !=
              cachedFileModified) {
        await _removeCachedThumbnail(fileEntry.path);
        return null;
      }

      // 检查缩略图文件是否存在
      if (!await File(thumbnailPath).exists()) {
        await _removeCachedThumbnail(fileEntry.path);
        return null;
      }

      return thumbnailPath;
    } catch (e) {
      _logger.warning('从缓存获取缩略图失败: ${fileEntry.path}, 错误: $e');
      return null;
    }
  }

  /// 生成新的缩略图
  static Future<String?> _generateThumbnail(FileEntry fileEntry,
      {String? password}) async {
    try {
      if (_thumbnailCacheDir == null) {
        await initialize();
      }

      // 读取图片数据
      Uint8List imageData;
      if (fileEntry.isEncrypted && password != null) {
        // 解密图片
        final encryptedData = await File(fileEntry.path).readAsBytes();
        imageData = EncryptionService.decryptData(encryptedData, password);
      } else {
        imageData = await File(fileEntry.path).readAsBytes();
      }

      // 解码图片
      img.Image? image = img.decodeImage(imageData);
      if (image == null) {
        _logger.warning('无法解码图片: ${fileEntry.path}');
        return null;
      }

      // 生成缩略图
      img.Image thumbnail;
      if (image.width > image.height) {
        thumbnail = img.copyResize(image, width: _thumbnailSize);
      } else {
        thumbnail = img.copyResize(image, height: _thumbnailSize);
      }

      // 转换为JPEG格式以减小文件大小
      final thumbnailData = img.encodeJpg(thumbnail, quality: 85);

      // 生成缩略图文件名
      final fileHash = EncryptionService.calculateHash(
          Uint8List.fromList(fileEntry.path.codeUnits));
      final thumbnailFileName = '${fileHash.substring(0, 16)}.jpg';
      final thumbnailPath = path.join(_thumbnailCacheDir!, thumbnailFileName);

      // 保存缩略图
      await File(thumbnailPath).writeAsBytes(thumbnailData);

      // 保存到缓存数据库
      await _saveThumbnailCache(fileEntry, thumbnailPath);

      _logger.fine('缩略图生成完成: ${fileEntry.path} -> $thumbnailPath');
      return thumbnailPath;
    } catch (e) {
      _logger.warning('生成缩略图失败: ${fileEntry.path}, 错误: $e');
      return null;
    }
  }

  /// 保存缩略图缓存信息
  static Future<void> _saveThumbnailCache(
      FileEntry fileEntry, String thumbnailPath) async {
    try {
      final db = await DatabaseService.database;
      await db.insert(
        'thumbnail_cache',
        {
          'file_path': fileEntry.path,
          'thumbnail_path': thumbnailPath,
          'created_at': DateTime.now().millisecondsSinceEpoch,
          'file_size': fileEntry.size,
          'file_modified': fileEntry.lastModified?.millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      _logger.warning('保存缩略图缓存失败: ${fileEntry.path}, 错误: $e');
    }
  }

  /// 移除缓存的缩略图
  static Future<void> _removeCachedThumbnail(String filePath) async {
    try {
      final db = await DatabaseService.database;

      // 获取缩略图路径
      final results = await db.query(
        'thumbnail_cache',
        columns: ['thumbnail_path'],
        where: 'file_path = ?',
        whereArgs: [filePath],
      );

      // 删除缩略图文件
      for (final result in results) {
        final thumbnailPath = result['thumbnail_path'] as String;
        final thumbnailFile = File(thumbnailPath);
        if (await thumbnailFile.exists()) {
          await thumbnailFile.delete();
        }
      }

      // 从数据库中删除记录
      await db.delete(
        'thumbnail_cache',
        where: 'file_path = ?',
        whereArgs: [filePath],
      );
    } catch (e) {
      _logger.warning('移除缓存缩略图失败: $filePath, 错误: $e');
    }
  }

  /// 清理过期的缩略图
  static Future<void> _cleanupExpiredThumbnails() async {
    try {
      final db = await DatabaseService.database;
      final expireTime =
          DateTime.now().subtract(const Duration(days: _cacheExpiryDays));

      // 获取过期的缩略图
      final expiredThumbnails = await db.query(
        'thumbnail_cache',
        where: 'created_at < ?',
        whereArgs: [expireTime.millisecondsSinceEpoch],
      );

      // 删除过期的缩略图文件
      for (final thumbnail in expiredThumbnails) {
        final thumbnailPath = thumbnail['thumbnail_path'] as String;
        final thumbnailFile = File(thumbnailPath);
        if (await thumbnailFile.exists()) {
          await thumbnailFile.delete();
        }
      }

      // 从数据库中删除过期记录
      final deletedCount = await db.delete(
        'thumbnail_cache',
        where: 'created_at < ?',
        whereArgs: [expireTime.millisecondsSinceEpoch],
      );

      _logger.info('清理了 $deletedCount 个过期缩略图');
    } catch (e) {
      _logger.warning('清理过期缩略图失败: $e');
    }
  }

  /// 清空所有缩略图缓存
  static Future<void> clearAllThumbnails() async {
    try {
      final db = await DatabaseService.database;

      // 获取所有缩略图路径
      final thumbnails = await db.query('thumbnail_cache');

      // 删除所有缩略图文件
      for (final thumbnail in thumbnails) {
        final thumbnailPath = thumbnail['thumbnail_path'] as String;
        final thumbnailFile = File(thumbnailPath);
        if (await thumbnailFile.exists()) {
          await thumbnailFile.delete();
        }
      }

      // 清空数据库表
      await db.delete('thumbnail_cache');

      _logger.info('已清空所有缩略图缓存');
    } catch (e) {
      _logger.severe('清空缩略图缓存失败: $e');
    }
  }

  /// 获取缩略图缓存统计信息
  static Future<Map<String, dynamic>> getCacheStats() async {
    try {
      final db = await DatabaseService.database;

      // 获取缓存条目数量
      final countResult =
          await db.rawQuery('SELECT COUNT(*) as count FROM thumbnail_cache');
      final count = countResult.first['count'] as int;

      // 计算缓存文件总大小
      int totalSize = 0;
      if (_thumbnailCacheDir != null) {
        final cacheDir = Directory(_thumbnailCacheDir!);
        if (await cacheDir.exists()) {
          await for (final entity in cacheDir.list()) {
            if (entity is File) {
              final stat = await entity.stat();
              totalSize += stat.size;
            }
          }
        }
      }

      return {
        'count': count,
        'totalSize': totalSize,
        'cacheDir': _thumbnailCacheDir,
      };
    } catch (e) {
      _logger.warning('获取缓存统计信息失败: $e');
      return {
        'count': 0,
        'totalSize': 0,
        'cacheDir': _thumbnailCacheDir,
      };
    }
  }

  /// 预生成目录中所有图片的缩略图
  static Future<void> preGenerateThumbnails(
    List<FileEntry> entries, {
    String? password,
    Function(int processed, int total)? onProgress,
  }) async {
    final imageEntries = entries.where(_isSupportedImageFile).toList();

    for (int i = 0; i < imageEntries.length; i++) {
      try {
        await getThumbnail(imageEntries[i], password: password);
        onProgress?.call(i + 1, imageEntries.length);
      } catch (e) {
        _logger.warning('预生成缩略图失败: ${imageEntries[i].path}, 错误: $e');
      }
    }
  }
}

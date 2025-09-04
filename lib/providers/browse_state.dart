import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/services.dart';

/// 文件浏览状态管理
class BrowseState extends ChangeNotifier {
  String? _currentPath;
  List<FileEntry> _currentEntries = [];
  bool _isLoading = false;
  String? _error;
  String? _password;
  bool _decryptFiles = false;
  bool _decryptDirectories = false;
  
  // 导航历史
  final List<String> _navigationHistory = [];
  int _currentHistoryIndex = -1;
  
  // 缩略图缓存
  final Map<String, String?> _thumbnailCache = {};
  
  String? get currentPath => _currentPath;
  List<FileEntry> get currentEntries => List.unmodifiable(_currentEntries);
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get password => _password;
  bool get decryptFiles => _decryptFiles;
  bool get decryptDirectories => _decryptDirectories;
  bool get canGoBack => _currentHistoryIndex > 0;
  bool get canGoForward => _currentHistoryIndex < _navigationHistory.length - 1;
  
  /// 浏览目录
  Future<void> browseDirectory(String path) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      final entries = await FileOperationService.listDirectory(
        path, 
        password: _decryptFiles || _decryptDirectories ? _password : null,
      );
      
      _currentPath = path;
      _currentEntries = entries;
      _error = null;
      
      // 更新导航历史
      _updateNavigationHistory(path);
      
      // 预生成缩略图
      _preGenerateThumbnails();
      
    } catch (e) {
      _error = e.toString();
      debugPrint('浏览目录失败: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// 更新导航历史
  void _updateNavigationHistory(String path) {
    // 如果当前不在历史的末尾，移除后面的历史
    if (_currentHistoryIndex < _navigationHistory.length - 1) {
      _navigationHistory.removeRange(_currentHistoryIndex + 1, _navigationHistory.length);
    }
    
    // 添加新路径到历史
    _navigationHistory.add(path);
    _currentHistoryIndex = _navigationHistory.length - 1;
    
    // 保持历史记录不超过50条
    if (_navigationHistory.length > 50) {
      _navigationHistory.removeAt(0);
      _currentHistoryIndex--;
    }
  }
  
  /// 后退
  Future<void> goBack() async {
    if (canGoBack) {
      _currentHistoryIndex--;
      final path = _navigationHistory[_currentHistoryIndex];
      await _navigateToHistoryPath(path);
    }
  }
  
  /// 前进
  Future<void> goForward() async {
    if (canGoForward) {
      _currentHistoryIndex++;
      final path = _navigationHistory[_currentHistoryIndex];
      await _navigateToHistoryPath(path);
    }
  }
  
  /// 导航到历史路径（不更新历史）
  Future<void> _navigateToHistoryPath(String path) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      final entries = await FileOperationService.listDirectory(
        path, 
        password: _decryptFiles || _decryptDirectories ? _password : null,
      );
      
      _currentPath = path;
      _currentEntries = entries;
      _error = null;
      
      // 预生成缩略图
      _preGenerateThumbnails();
      
    } catch (e) {
      _error = e.toString();
      debugPrint('导航到历史路径失败: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// 进入子目录
  Future<void> enterDirectory(FileEntry entry) async {
    if (!entry.isDirectory) return;
    
    String targetPath = entry.path;
    
    // 如果需要解密目录名
    if (_decryptDirectories && entry.isEncrypted && _password != null) {
      targetPath = entry.path; // FileOperationService 已经处理了解密
    }
    
    await browseDirectory(targetPath);
  }
  
  /// 设置密码
  void setPassword(String? password) {
    _password = password;
    notifyListeners();
  }
  
  /// 设置解密选项
  void setDecryptOptions({bool? files, bool? directories}) {
    if (files != null) _decryptFiles = files;
    if (directories != null) _decryptDirectories = directories;
    notifyListeners();
    
    // 如果当前有路径，重新加载
    if (_currentPath != null) {
      browseDirectory(_currentPath!);
    }
  }
  
  /// 刷新当前目录
  Future<void> refresh() async {
    if (_currentPath != null) {
      await browseDirectory(_currentPath!);
    }
  }
  
  /// 获取文件缩略图
  Future<String?> getThumbnail(FileEntry entry) async {
    final cacheKey = entry.path;
    
    // 检查缓存
    if (_thumbnailCache.containsKey(cacheKey)) {
      return _thumbnailCache[cacheKey];
    }
    
    try {
      final thumbnailPath = await ThumbnailService.getThumbnail(
        entry,
        password: entry.isEncrypted ? _password : null,
      );
      
      _thumbnailCache[cacheKey] = thumbnailPath;
      return thumbnailPath;
    } catch (e) {
      debugPrint('获取缩略图失败: ${entry.path}, 错误: $e');
      _thumbnailCache[cacheKey] = null;
      return null;
    }
  }
  
  /// 预生成缩略图
  void _preGenerateThumbnails() {
    // 在后台预生成当前目录中图片的缩略图
    final imageEntries = _currentEntries.where((entry) => entry.isImage).toList();
    
    Future.microtask(() async {
      await ThumbnailService.preGenerateThumbnails(
        imageEntries,
        password: _password,
        onProgress: (processed, total) {
          // 可以在这里更新预生成进度
        },
      );
      
      // 通知界面更新缩略图
      notifyListeners();
    });
  }
  
  /// 清空缩略图缓存
  void clearThumbnailCache() {
    _thumbnailCache.clear();
    notifyListeners();
  }
  
  /// 重置状态
  void reset() {
    _currentPath = null;
    _currentEntries.clear();
    _isLoading = false;
    _error = null;
    _password = null;
    _decryptFiles = false;
    _decryptDirectories = false;
    _navigationHistory.clear();
    _currentHistoryIndex = -1;
    _thumbnailCache.clear();
    notifyListeners();
  }
}
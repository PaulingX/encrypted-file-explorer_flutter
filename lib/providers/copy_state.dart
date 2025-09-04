import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/services.dart';

/// 文件复制状态管理
class CopyState extends ChangeNotifier {
  CopyOperation? _currentOperation;
  CopyProgress? _progress;
  bool _isRunning = false;
  final List<String> _logs = [];

  CopyOperation? get currentOperation => _currentOperation;
  CopyProgress? get progress => _progress;
  bool get isRunning => _isRunning;
  List<String> get logs => List.unmodifiable(_logs);

  /// 开始复制操作
  Future<void> startCopy(CopyOperation operation) async {
    if (_isRunning) {
      throw Exception('复制操作正在进行中');
    }

    if (!operation.isValid) {
      throw Exception('复制操作配置无效');
    }

    _currentOperation = operation;
    _progress = null;
    _isRunning = true;
    _logs.clear();
    notifyListeners();

    _addLog('开始复制操作: ${operation.sourcePath} -> ${operation.targetPath}');

    try {
      await FileOperationService.copyFileOrDirectory(
        operation: operation,
        onProgress: _onProgress,
        onError: _onError,
      );

      _addLog('复制操作完成');
      await _saveOperationLog('SUCCESS', null);
    } catch (e) {
      _addLog('复制操作失败: $e');
      await _saveOperationLog('ERROR', e.toString());
    } finally {
      _isRunning = false;
      notifyListeners();
    }
  }

  /// 停止复制操作
  void stopCopy() {
    if (_isRunning) {
      _isRunning = false;
      _addLog('用户取消了复制操作');
      notifyListeners();
    }
  }

  /// 进度回调
  void _onProgress(CopyProgress progress) {
    _progress = progress;
    notifyListeners();
  }

  /// 错误回调
  void _onError(String error) {
    _addLog('错误: $error');
    notifyListeners();
  }

  /// 添加日志
  void _addLog(String message) {
    final timestamp = DateTime.now();
    final formattedTime = '${timestamp.hour.toString().padLeft(2, '0')}:'
        '${timestamp.minute.toString().padLeft(2, '0')}:'
        '${timestamp.second.toString().padLeft(2, '0')}';
    _logs.add('[$formattedTime] $message');

    // 保持最多1000条日志
    if (_logs.length > 1000) {
      _logs.removeRange(0, _logs.length - 1000);
    }

    notifyListeners();
  }

  /// 保存操作日志
  Future<void> _saveOperationLog(String status, String? error) async {
    if (_currentOperation == null) return;

    try {
      final db = await DatabaseService.database;
      await db.insert('operation_logs', {
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'operation': 'COPY',
        'sourcePath': _currentOperation!.sourcePath,
        'targetPath': _currentOperation!.targetPath,
        'status': status,
        'error': error,
        'details': _currentOperation!.toMap().toString(),
      });
    } catch (e) {
      debugPrint('保存操作日志失败: $e');
    }
  }

  /// 清空日志
  void clearLogs() {
    _logs.clear();
    notifyListeners();
  }

  /// 重置状态
  void reset() {
    _currentOperation = null;
    _progress = null;
    _isRunning = false;
    _logs.clear();
    notifyListeners();
  }
}

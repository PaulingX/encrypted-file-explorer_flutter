import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/providers.dart';

/// 文件复制选项卡
class CopyTab extends StatefulWidget {
  const CopyTab({super.key});

  @override
  _CopyTabState createState() => _CopyTabState();
}

class _CopyTabState extends State<CopyTab> {
  final _sourceController = TextEditingController();
  final _targetController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _encryptFiles = false;
  bool _decryptFiles = false;
  bool _encryptDirectories = false;
  bool _decryptDirectories = false;
  bool _replaceExisting = false;
  bool _skipOnError = false;
  bool _showPassword = false;

  @override
  void dispose() {
    _sourceController.dispose();
    _targetController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CopyState>(
      builder: (context, copyState, child) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 路径选择区域
              _buildPathSection(),
              const SizedBox(height: 24),

              // 加密选项区域
              _buildEncryptionSection(),
              const SizedBox(height: 24),

              // 其他选项区域
              _buildOptionsSection(),
              const SizedBox(height: 24),

              // 控制按钮
              _buildControlButtons(copyState),
              const SizedBox(height: 24),

              // 进度显示
              if (copyState.progress != null)
                _buildProgressSection(copyState.progress!),

              // 日志显示
              Expanded(
                child: _buildLogSection(copyState),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 构建路径选择区域
  Widget _buildPathSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '路径选择',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),

            // 源文件夹
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _sourceController,
                    decoration: const InputDecoration(
                      labelText: '源文件夹',
                      hintText: '选择要复制的源文件夹',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.folder_open),
                    ),
                    readOnly: true,
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _selectSourcePath,
                  child: const Text('浏览...'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 目标文件夹
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _targetController,
                    decoration: const InputDecoration(
                      labelText: '目标文件夹',
                      hintText: '选择复制到的目标文件夹',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.folder),
                    ),
                    readOnly: true,
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _selectTargetPath,
                  child: const Text('浏览...'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 构建加密选项区域
  Widget _buildEncryptionSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '加密/解密选项',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),

            // 加密选项
            Row(
              children: [
                Expanded(
                  child: CheckboxListTile(
                    title: const Text('加密文件'),
                    subtitle: const Text('使用AES-256加密文件内容'),
                    value: _encryptFiles,
                    onChanged: (value) {
                      setState(() {
                        _encryptFiles = value ?? false;
                        if (_encryptFiles) _decryptFiles = false;
                      });
                    },
                  ),
                ),
                Expanded(
                  child: CheckboxListTile(
                    title: const Text('加密目录名'),
                    subtitle: const Text('加密文件夹名称'),
                    value: _encryptDirectories,
                    onChanged: (value) {
                      setState(() {
                        _encryptDirectories = value ?? false;
                        if (_encryptDirectories) _decryptDirectories = false;
                      });
                    },
                  ),
                ),
              ],
            ),

            // 解密选项
            Row(
              children: [
                Expanded(
                  child: CheckboxListTile(
                    title: const Text('解密文件'),
                    subtitle: const Text('解密已加密的文件'),
                    value: _decryptFiles,
                    onChanged: (value) {
                      setState(() {
                        _decryptFiles = value ?? false;
                        if (_decryptFiles) _encryptFiles = false;
                      });
                    },
                  ),
                ),
                Expanded(
                  child: CheckboxListTile(
                    title: const Text('解密目录名'),
                    subtitle: const Text('解密已加密的文件夹名称'),
                    value: _decryptDirectories,
                    onChanged: (value) {
                      setState(() {
                        _decryptDirectories = value ?? false;
                        if (_decryptDirectories) _encryptDirectories = false;
                      });
                    },
                  ),
                ),
              ],
            ),

            // 密码输入
            if (_encryptFiles ||
                _decryptFiles ||
                _encryptDirectories ||
                _decryptDirectories)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: TextField(
                  controller: _passwordController,
                  decoration: InputDecoration(
                    labelText: '密码',
                    hintText: '输入加密/解密密码',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(_showPassword
                          ? Icons.visibility_off
                          : Icons.visibility),
                      onPressed: () {
                        setState(() {
                          _showPassword = !_showPassword;
                        });
                      },
                    ),
                  ),
                  obscureText: !_showPassword,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 构建其他选项区域
  Widget _buildOptionsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '其他选项',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: CheckboxListTile(
                    title: const Text('替换已存在文件'),
                    subtitle: const Text('如果目标文件已存在，直接替换'),
                    value: _replaceExisting,
                    onChanged: (value) {
                      setState(() {
                        _replaceExisting = value ?? false;
                      });
                    },
                  ),
                ),
                Expanded(
                  child: CheckboxListTile(
                    title: const Text('遇到错误时跳过'),
                    subtitle: const Text('遇到错误时跳过当前文件继续复制'),
                    value: _skipOnError,
                    onChanged: (value) {
                      setState(() {
                        _skipOnError = value ?? false;
                      });
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 构建控制按钮
  Widget _buildControlButtons(CopyState copyState) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ElevatedButton.icon(
          onPressed: copyState.isRunning ? null : _startCopy,
          icon: const Icon(Icons.play_arrow),
          label: const Text('开始复制'),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
        ),
        const SizedBox(width: 16),
        ElevatedButton.icon(
          onPressed: copyState.isRunning ? _stopCopy : null,
          icon: const Icon(Icons.stop),
          label: const Text('取消复制'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
        ),
        const SizedBox(width: 16),
        ElevatedButton.icon(
          onPressed: _resetForm,
          icon: const Icon(Icons.refresh),
          label: const Text('重置'),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
        ),
      ],
    );
  }

  /// 构建进度显示区域
  Widget _buildProgressSection(CopyProgress progress) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '复制进度',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),

            // 整体进度条
            LinearProgressIndicator(
              value: progress.overallProgress / 100.0,
              backgroundColor:
                  Theme.of(context).colorScheme.surfaceContainerHighest,
            ),
            const SizedBox(height: 8),

            // 进度信息
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${progress.overallProgress.toStringAsFixed(1)}%'),
                Text(progress.formattedTransferSpeed),
              ],
            ),
            const SizedBox(height: 12),

            // 详细信息
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '当前文件:',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      Text(
                        progress.currentFile.isEmpty
                            ? '无'
                            : progress.currentFile,
                        style: Theme.of(context).textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${progress.processedFiles}/${progress.totalFiles} 文件',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (progress.estimatedRemainingTime != null)
                      Text(
                        '剩余: ${_formatDuration(progress.estimatedRemainingTime!)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 构建日志显示区域
  Widget _buildLogSection(CopyState copyState) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Text(
                  '操作日志',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: copyState.logs.isNotEmpty
                      ? () {
                          context.read<CopyState>().clearLogs();
                        }
                      : null,
                  icon: const Icon(Icons.clear),
                  label: const Text('清空'),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                border: Border.all(color: Theme.of(context).dividerColor),
                borderRadius: BorderRadius.circular(4),
              ),
              child: copyState.logs.isEmpty
                  ? Center(
                      child: Text(
                        '暂无日志',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).hintColor,
                            ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(8),
                      itemCount: copyState.logs.length,
                      itemBuilder: (context, index) {
                        final log = copyState.logs[index];
                        return SelectableText(
                          log,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontFamily: 'monospace',
                                  ),
                        );
                      },
                    ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  /// 选择源路径
  Future<void> _selectSourcePath() async {
    final result = await FilePicker.platform.getDirectoryPath(
      dialogTitle: '选择源文件夹',
    );

    if (result != null) {
      _sourceController.text = result;
      context.read<AppState>().addRecentPath(result);
    }
  }

  /// 选择目标路径
  Future<void> _selectTargetPath() async {
    final result = await FilePicker.platform.getDirectoryPath(
      dialogTitle: '选择目标文件夹',
    );

    if (result != null) {
      _targetController.text = result;
      context.read<AppState>().addRecentPath(result);
    }
  }

  /// 开始复制
  Future<void> _startCopy() async {
    if (_sourceController.text.isEmpty || _targetController.text.isEmpty) {
      _showErrorDialog('请选择源文件夹和目标文件夹');
      return;
    }

    if ((_encryptFiles ||
            _decryptFiles ||
            _encryptDirectories ||
            _decryptDirectories) &&
        _passwordController.text.isEmpty) {
      _showErrorDialog('请输入加密/解密密码');
      return;
    }

    final operation = CopyOperation(
      sourcePath: _sourceController.text,
      targetPath: _targetController.text,
      encryptFiles: _encryptFiles,
      decryptFiles: _decryptFiles,
      encryptDirectories: _encryptDirectories,
      decryptDirectories: _decryptDirectories,
      password:
          _passwordController.text.isNotEmpty ? _passwordController.text : null,
      replaceExisting: _replaceExisting,
      skipOnError: _skipOnError,
    );

    try {
      await context.read<CopyState>().startCopy(operation);
    } catch (e) {
      _showErrorDialog('启动复制失败: $e');
    }
  }

  /// 停止复制
  void _stopCopy() {
    context.read<CopyState>().stopCopy();
  }

  /// 重置表单
  void _resetForm() {
    _sourceController.clear();
    _targetController.clear();
    _passwordController.clear();
    setState(() {
      _encryptFiles = false;
      _decryptFiles = false;
      _encryptDirectories = false;
      _decryptDirectories = false;
      _replaceExisting = false;
      _skipOnError = false;
      _showPassword = false;
    });
    context.read<CopyState>().reset();
  }

  /// 显示错误对话框
  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('错误'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  /// 格式化时间间隔
  String _formatDuration(Duration duration) {
    if (duration.inHours > 0) {
      return '${duration.inHours}:${(duration.inMinutes % 60).toString().padLeft(2, '0')}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';
    } else {
      return '${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';
    }
  }
}

import 'package:encrypted_file_explorer/services/encryption_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/providers.dart';
import '../models/models.dart';

/// 设置对话框
class SettingsDialog extends StatefulWidget {
  const SettingsDialog({super.key});

  @override
  _SettingsDialogState createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  late AppConfig _tempConfig;

  @override
  void initState() {
    super.initState();
    _tempConfig = context.read<AppState>().config;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('设置'),
      content: SizedBox(
        width: 500,
        height: 400,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 主题设置
              _buildSection(
                '外观',
                [
                  ListTile(
                    title: const Text('主题'),
                    subtitle: DropdownButton<String>(
                      value: _tempConfig.theme,
                      onChanged: (value) {
                        setState(() {
                          _tempConfig = _tempConfig.copyWith(theme: value);
                        });
                      },
                      items: const [
                        DropdownMenuItem(value: 'system', child: Text('跟随系统')),
                        DropdownMenuItem(value: 'light', child: Text('浅色主题')),
                        DropdownMenuItem(value: 'dark', child: Text('深色主题')),
                      ],
                    ),
                  ),
                ],
              ),

              // 性能设置
              _buildSection(
                '性能',
                [
                  ListTile(
                    title: const Text('最大并发操作数'),
                    subtitle: Slider(
                      value: _tempConfig.maxConcurrentOperations.toDouble(),
                      min: 1,
                      max: 8,
                      divisions: 7,
                      label: _tempConfig.maxConcurrentOperations.toString(),
                      onChanged: (value) {
                        setState(() {
                          _tempConfig = _tempConfig.copyWith(
                            maxConcurrentOperations: value.round(),
                          );
                        });
                      },
                    ),
                  ),
                  ListTile(
                    title: const Text('缓冲区大小'),
                    subtitle: DropdownButton<int>(
                      value: _tempConfig.bufferSize,
                      onChanged: (value) {
                        setState(() {
                          _tempConfig = _tempConfig.copyWith(bufferSize: value);
                        });
                      },
                      items: const [
                        DropdownMenuItem(value: 32768, child: Text('32 KB')),
                        DropdownMenuItem(value: 65536, child: Text('64 KB')),
                        DropdownMenuItem(value: 131072, child: Text('128 KB')),
                        DropdownMenuItem(value: 262144, child: Text('256 KB')),
                        DropdownMenuItem(value: 524288, child: Text('512 KB')),
                        DropdownMenuItem(value: 1048576, child: Text('1 MB')),
                      ],
                    ),
                  ),
                ],
              ),

              // 功能设置
              _buildSection(
                '功能',
                [
                  SwitchListTile(
                    title: const Text('自动生成缩略图'),
                    subtitle: const Text('为图片文件自动生成缩略图'),
                    value: _tempConfig.autoGenerateThumbnails,
                    onChanged: (value) {
                      setState(() {
                        _tempConfig = _tempConfig.copyWith(
                          autoGenerateThumbnails: value,
                        );
                      });
                    },
                  ),
                  SwitchListTile(
                    title: const Text('启用日志记录'),
                    subtitle: const Text('记录详细的操作日志'),
                    value: _tempConfig.enableLogging,
                    onChanged: (value) {
                      setState(() {
                        _tempConfig =
                            _tempConfig.copyWith(enableLogging: value);
                      });
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        ElevatedButton(
          onPressed: () {
            context.read<AppState>().updateConfig(_tempConfig);
            Navigator.of(context).pop();
          },
          child: const Text('保存'),
        ),
      ],
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
        ),
        ...children,
        const Divider(),
      ],
    );
  }
}

/// 密码强度指示器
class PasswordStrengthIndicator extends StatelessWidget {
  final String password;

  const PasswordStrengthIndicator({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    final strength = _evaluatePasswordStrength(password);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: _getStrengthValue(strength),
          backgroundColor: Colors.grey[300],
          valueColor: AlwaysStoppedAnimation(_getStrengthColor(strength)),
        ),
        const SizedBox(height: 4),
        Text(
          _getStrengthText(strength),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: _getStrengthColor(strength),
              ),
        ),
      ],
    );
  }

  PasswordStrength _evaluatePasswordStrength(String password) {
    if (password.isEmpty) return PasswordStrength.veryWeak;

    int score = 0;

    // 长度评分
    if (password.length >= 8) score += 1;
    if (password.length >= 12) score += 1;
    if (password.length >= 16) score += 1;

    // 字符类型评分
    if (RegExp(r'[a-z]').hasMatch(password)) score += 1;
    if (RegExp(r'[A-Z]').hasMatch(password)) score += 1;
    if (RegExp(r'[0-9]').hasMatch(password)) score += 1;
    if (RegExp(r'[!@#\$%^&*(),.?\":{}|<>]').hasMatch(password)) score += 1;

    // 复杂性评分
    if (password.length > 12 &&
        RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[!@#\$%^&*])')
            .hasMatch(password)) {
      score += 1;
    }

    if (score <= 2) return PasswordStrength.veryWeak;
    if (score <= 4) return PasswordStrength.weak;
    if (score <= 6) return PasswordStrength.medium;
    if (score <= 7) return PasswordStrength.strong;
    return PasswordStrength.veryStrong;
  }

  double _getStrengthValue(PasswordStrength strength) {
    switch (strength) {
      case PasswordStrength.veryWeak:
        return 0.2;
      case PasswordStrength.weak:
        return 0.4;
      case PasswordStrength.medium:
        return 0.6;
      case PasswordStrength.strong:
        return 0.8;
      case PasswordStrength.veryStrong:
        return 1.0;
    }
  }

  Color _getStrengthColor(PasswordStrength strength) {
    switch (strength) {
      case PasswordStrength.veryWeak:
        return Colors.red[700]!;
      case PasswordStrength.weak:
        return Colors.orange[700]!;
      case PasswordStrength.medium:
        return Colors.yellow[700]!;
      case PasswordStrength.strong:
        return Colors.lightGreen[700]!;
      case PasswordStrength.veryStrong:
        return Colors.green[700]!;
    }
  }

  String _getStrengthText(PasswordStrength strength) {
    switch (strength) {
      case PasswordStrength.veryWeak:
        return '很弱';
      case PasswordStrength.weak:
        return '弱';
      case PasswordStrength.medium:
        return '中等';
      case PasswordStrength.strong:
        return '强';
      case PasswordStrength.veryStrong:
        return '很强';
    }
  }
}

/// 加载指示器
class LoadingIndicator extends StatelessWidget {
  final String? message;

  const LoadingIndicator({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(
              message!,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ],
      ),
    );
  }
}

/// 错误显示组件
class ErrorDisplay extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const ErrorDisplay({
    super.key,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 16),
          Text(
            '出现错误',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('重试'),
            ),
          ],
        ],
      ),
    );
  }
}

/// 确认对话框
class ConfirmDialog extends StatelessWidget {
  final String title;
  final String message;
  final String? confirmText;
  final String? cancelText;
  final bool isDangerous;

  const ConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    this.confirmText,
    this.cancelText,
    this.isDangerous = false,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(cancelText ?? '取消'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: isDangerous
              ? ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                  foregroundColor: Theme.of(context).colorScheme.onError,
                )
              : null,
          child: Text(confirmText ?? '确定'),
        ),
      ],
    );
  }

  /// 显示确认对话框
  static Future<bool> show({
    required BuildContext context,
    required String title,
    required String message,
    String? confirmText,
    String? cancelText,
    bool isDangerous = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => ConfirmDialog(
        title: title,
        message: message,
        confirmText: confirmText,
        cancelText: cancelText,
        isDangerous: isDangerous,
      ),
    );

    return result ?? false;
  }
}

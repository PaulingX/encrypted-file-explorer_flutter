import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/models.dart';
import '../providers/providers.dart';

/// 文件浏览选项卡
class BrowseTab extends StatefulWidget {
  const BrowseTab({super.key});

  @override
  _BrowseTabState createState() => _BrowseTabState();
}

class _BrowseTabState extends State<BrowseTab> {
  final _pathController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _showPassword = false;
  double _thumbnailSize = 120.0;

  @override
  void dispose() {
    _pathController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BrowseState>(builder: (context, browseState, child) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 路径和控制区域
            _buildPathSection(browseState),
            const SizedBox(height: 16),

            // 解密选项区域
            _buildDecryptionSection(browseState),
            const SizedBox(height: 16),

            // 导航区域
            _buildNavigationSection(browseState),
            const SizedBox(height: 16),

            // 文件浏览区域
            Expanded(
              child: _buildFileView(browseState),
            ),
          ],
        ),
      );
    });
  }

  /// 构建路径选择区域
  Widget _buildPathSection(BrowseState browseState) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '文件夹浏览',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _pathController,
                    decoration: const InputDecoration(
                      labelText: '当前路径',
                      hintText: '选择要浏览的文件夹',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.folder_open),
                    ),
                    readOnly: true,
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _selectPath,
                  child: const Text('选择文件夹'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: browseState.currentPath != null
                      ? _refreshDirectory
                      : null,
                  child: const Icon(Icons.refresh),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 构建解密选项区域
  Widget _buildDecryptionSection(BrowseState browseState) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '解密选项',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: CheckboxListTile(
                    title: const Text('解密文件'),
                    subtitle: const Text('自动解密加密的文件内容'),
                    value: browseState.decryptFiles,
                    onChanged: (value) {
                      browseState.setDecryptOptions(files: value);
                    },
                  ),
                ),
                Expanded(
                  child: CheckboxListTile(
                    title: const Text('解密目录名'),
                    subtitle: const Text('解密已加密的文件夹名称'),
                    value: browseState.decryptDirectories,
                    onChanged: (value) {
                      browseState.setDecryptOptions(directories: value);
                    },
                  ),
                ),
              ],
            ),

            // 密码输入
            if (browseState.decryptFiles || browseState.decryptDirectories)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _passwordController,
                        decoration: InputDecoration(
                          labelText: '解密密码',
                          hintText: '输入解密密码',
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
                        onChanged: (value) {
                          browseState
                              .setPassword(value.isNotEmpty ? value : null);
                        },
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 构建导航区域
  Widget _buildNavigationSection(BrowseState browseState) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // 导航按钮
            IconButton(
              onPressed: browseState.canGoBack ? browseState.goBack : null,
              icon: const Icon(Icons.arrow_back),
              tooltip: '后退',
            ),
            IconButton(
              onPressed:
                  browseState.canGoForward ? browseState.goForward : null,
              icon: const Icon(Icons.arrow_forward),
              tooltip: '前进',
            ),

            const SizedBox(width: 16),

            // 当前路径显示
            Expanded(
              child: Text(
                browseState.currentPath ?? '未选择文件夹',
                style: Theme.of(context).textTheme.bodyMedium,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            const SizedBox(width: 16),

            // 缩略图大小滑块
            const Text('缩略图大小:'),
            const SizedBox(width: 8),
            SizedBox(
              width: 100,
              child: Slider(
                value: _thumbnailSize,
                min: 80.0,
                max: 200.0,
                divisions: 6,
                onChanged: (value) {
                  setState(() {
                    _thumbnailSize = value;
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建文件视图
  Widget _buildFileView(BrowseState browseState) {
    if (browseState.isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('加载中...'),
          ],
        ),
      );
    }

    if (browseState.error != null) {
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
              '加载失败',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              browseState.error!,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _refreshDirectory,
              child: const Text('重试'),
            ),
          ],
        ),
      );
    }

    if (browseState.currentPath == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.folder_open,
              size: 64,
              color: Theme.of(context).hintColor,
            ),
            const SizedBox(height: 16),
            Text(
              '请选择要浏览的文件夹',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).hintColor,
                  ),
            ),
          ],
        ),
      );
    }

    final entries = browseState.currentEntries;
    if (entries.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.folder_off,
              size: 64,
              color: Theme.of(context).hintColor,
            ),
            const SizedBox(height: 16),
            Text(
              '文件夹为空',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).hintColor,
                  ),
            ),
          ],
        ),
      );
    }

    return Card(
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount:
              (MediaQuery.of(context).size.width / (_thumbnailSize + 20))
                  .floor(),
          childAspectRatio: 0.8,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
        ),
        itemCount: entries.length,
        itemBuilder: (context, index) {
          final entry = entries[index];
          return _buildFileItem(entry, browseState);
        },
      ),
    );
  }

  /// 构建单个文件项
  Widget _buildFileItem(FileEntry entry, BrowseState browseState) {
    return InkWell(
      onTap: () => _handleFileItemTap(entry, browseState),
      onSecondaryTap: () => _showFileContextMenu(entry),
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              // 图标/缩略图
              Expanded(
                child: _buildFileIcon(entry, browseState),
              ),
              const SizedBox(height: 8),

              // 文件名
              Text(
                entry.displayName,
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              // 文件信息
              if (!entry.isDirectory && entry.size != null)
                Text(
                  entry.formattedSize,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).hintColor,
                      ),
                ),

              // 加密标识
              if (entry.isEncrypted)
                Icon(
                  Icons.lock,
                  size: 16,
                  color: Theme.of(context).colorScheme.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// 构建文件图标
  Widget _buildFileIcon(FileEntry entry, BrowseState browseState) {
    if (entry.isDirectory) {
      return Icon(
        entry.isEncrypted ? Icons.folder_special : Icons.folder,
        size: _thumbnailSize * 0.6,
        color: Theme.of(context).colorScheme.primary,
      );
    }

    if (entry.isImage) {
      return FutureBuilder<String?>(
        future: browseState.getThumbnail(entry),
        builder: (context, snapshot) {
          if (snapshot.hasData && snapshot.data != null) {
            return ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image.file(
                File(snapshot.data!),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return _getFileIcon(entry);
                },
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          }

          return _getFileIcon(entry);
        },
      );
    }

    return _getFileIcon(entry);
  }

  /// 获取文件图标
  Widget _getFileIcon(FileEntry entry) {
    IconData iconData;

    if (entry.isImage) {
      iconData = Icons.image;
    } else {
      switch (entry.extension) {
        case 'pdf':
          iconData = Icons.picture_as_pdf;
          break;
        case 'doc':
        case 'docx':
          iconData = Icons.description;
          break;
        case 'xls':
        case 'xlsx':
          iconData = Icons.table_chart;
          break;
        case 'ppt':
        case 'pptx':
          iconData = Icons.slideshow;
          break;
        case 'txt':
          iconData = Icons.text_snippet;
          break;
        case 'zip':
        case 'rar':
        case '7z':
          iconData = Icons.archive;
          break;
        case 'mp3':
        case 'wav':
        case 'flac':
          iconData = Icons.audiotrack;
          break;
        case 'mp4':
        case 'avi':
        case 'mkv':
          iconData = Icons.video_file;
          break;
        default:
          iconData = Icons.insert_drive_file;
      }
    }

    return Icon(
      iconData,
      size: _thumbnailSize * 0.6,
      color: entry.isEncrypted
          ? Theme.of(context).colorScheme.secondary
          : Theme.of(context).colorScheme.primary,
    );
  }

  /// 处理文件项点击
  void _handleFileItemTap(FileEntry entry, BrowseState browseState) {
    if (entry.isDirectory) {
      browseState.enterDirectory(entry);
    } else {
      _openFile(entry);
    }
  }

  /// 打开文件
  Future<void> _openFile(FileEntry entry) async {
    try {
      final uri = Uri.file(entry.path);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        _showErrorDialog('无法打开文件: ${entry.displayName}');
      }
    } catch (e) {
      _showErrorDialog('打开文件失败: $e');
    }
  }

  /// 显示文件右键菜单
  void _showFileContextMenu(FileEntry entry) {
    // TODO: 实现右键菜单
  }

  /// 选择路径
  Future<void> _selectPath() async {
    final result = await FilePicker.platform.getDirectoryPath(
      dialogTitle: '选择要浏览的文件夹',
    );

    if (result != null) {
      _pathController.text = result;
      context.read<AppState>().addRecentPath(result);
      context.read<BrowseState>().browseDirectory(result);
    }
  }

  /// 刷新目录
  void _refreshDirectory() {
    context.read<BrowseState>().refresh();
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
}

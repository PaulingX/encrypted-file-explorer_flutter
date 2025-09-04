import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/providers.dart';
import '../widgets/widgets.dart';
import 'copy_tab.dart';
import 'browse_tab.dart';

/// 主屏幕，包含选项卡和菜单栏
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  int _currentTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (_currentTabIndex != _tabController.index) {
        setState(() {
          _currentTabIndex = _tabController.index;
        });
      }
    });

    // 初始化应用状态
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppState>().initialize();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, appState, child) {
        if (!appState.isInitialized) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    '正在初始化...',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('文件夹复制查看工具'),
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            elevation: 2,
            actions: [
              // 设置按钮
              IconButton(
                icon: const Icon(Icons.settings),
                onPressed: () => _showSettingsDialog(context),
                tooltip: '设置',
              ),
              // 关于按钮
              IconButton(
                icon: const Icon(Icons.info_outline),
                onPressed: () => _showAboutDialog(context),
                tooltip: '关于',
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: Theme.of(context).colorScheme.onPrimary,
              labelColor: Theme.of(context).colorScheme.onPrimary,
              unselectedLabelColor:
                  Theme.of(context).colorScheme.onPrimary.withOpacity(0.7),
              tabs: const [
                Tab(
                  icon: Icon(Icons.file_copy),
                  text: '文件复制',
                ),
                Tab(
                  icon: Icon(Icons.folder_open),
                  text: '查看',
                ),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              CopyTab(),
              BrowseTab(),
            ],
          ),
          bottomNavigationBar: _buildStatusBar(context),
        );
      },
    );
  }

  /// 构建状态栏
  Widget _buildStatusBar(BuildContext context) {
    return Consumer2<CopyState, BrowseState>(
      builder: (context, copyState, browseState, child) {
        String statusText = '就绪';
        Color? backgroundColor;

        if (copyState.isRunning) {
          statusText = copyState.progress?.status ?? '复制中...';
          backgroundColor =
              Theme.of(context).colorScheme.primary.withOpacity(0.1);
        } else if (browseState.isLoading) {
          statusText = '加载中...';
          backgroundColor =
              Theme.of(context).colorScheme.primary.withOpacity(0.1);
        } else if (browseState.error != null) {
          statusText = '错误: ${browseState.error}';
          backgroundColor =
              Theme.of(context).colorScheme.error.withOpacity(0.1);
        } else if (browseState.currentPath != null) {
          final entries = browseState.currentEntries;
          final fileCount = entries.where((e) => !e.isDirectory).length;
          final dirCount = entries.where((e) => e.isDirectory).length;
          statusText = '$dirCount 个文件夹, $fileCount 个文件';
        }

        return Container(
          height: 32,
          color: backgroundColor,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              if (copyState.isRunning || browseState.isLoading)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              Expanded(
                child: Text(
                  statusText,
                  style: Theme.of(context).textTheme.bodySmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (copyState.isRunning && copyState.progress != null)
                Text(
                  '${copyState.progress!.overallProgress.toStringAsFixed(1)}%',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// 显示设置对话框
  void _showSettingsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => SettingsDialog(),
    );
  }

  /// 显示关于对话框
  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AboutDialog(
        applicationName: '文件夹复制查看工具',
        applicationVersion: '1.0.0',
        applicationIcon: Icon(
          Icons.folder_copy,
          size: 64,
          color: Theme.of(context).colorScheme.primary,
        ),
        children: const [
          Text('一个功能强大的Flutter桌面应用，用于文件夹复制、加密和解密操作。'),
          SizedBox(height: 16),
          Text('功能特性：'),
          Text('• 智能文件夹复制'),
          Text('• AES-256加密/解密'),
          Text('• 缩略图显示'),
          Text('• 进度追踪'),
          Text('• 错误处理'),
          SizedBox(height: 16),
          Text('© 2024 文件夹复制查看工具'),
        ],
      ),
    );
  }
}

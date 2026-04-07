import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/app_state.dart';
import '../core/easy_share_paths.dart';
import '../theme/app_theme.dart';
import '../widgets/status_indicator.dart';
import '../widgets/url_card.dart';
import '../widgets/instruction_steps.dart';
import '../models/transfer_file.dart';
import 'transfers_screen.dart';

class ServerScreen extends StatefulWidget {
  const ServerScreen({super.key});

  @override
  State<ServerScreen> createState() => _ServerScreenState();
}

class _ServerScreenState extends State<ServerScreen> {
  @override
  void dispose() {
    // Server keeps running unless user explicitly stops
    super.dispose();
  }

  Future<void> _stopServer() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Stop Sharing?',
          style: Theme.of(ctx).textTheme.headlineMedium,
        ),
        content: Text(
          'This will close the server and disconnect any active transfers.',
          style: Theme.of(ctx).textTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Stop',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<AppState>().stopServer();
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _addFileForPcDownload() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
    );
    if (!mounted) return;
    if (result == null || result.files.isEmpty) return;

    final picked = result.files.single;
    final path = picked.path;
    if (path == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not read file path')),
      );
      return;
    }

    final src = File(path);
    if (!await src.exists()) return;

    try {
      final dir = await getEasyShareSaveDirectory();
      if (!await dir.exists()) await dir.create(recursive: true);
      final dest = await uniqueFileInDirectory(dir, picked.name);
      await src.copy(dest.path);
      await notifyAndroidMediaScanner(dest.path);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '“${picked.name}” is ready — refresh the list in your browser to download',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, appState, _) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Sharing Active'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: () => Navigator.of(context).pop(),
            ),
            actions: [
              if (appState.transfers.isNotEmpty)
                Stack(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.inbox_rounded),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TransfersScreen(),
                        ),
                      ),
                    ),
                    if (appState.completedCount > 0)
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${appState.completedCount}',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.background,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
          body: Container(
            decoration: const BoxDecoration(
              gradient: AppColors.backgroundGradient,
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),

                    // Status indicator
                    StatusIndicator(isActive: appState.isServerRunning)
                        .animate()
                        .fadeIn(duration: 400.ms),

                    const SizedBox(height: 28),

                    // URL Card
                    UrlCard(
                      url: appState.serverUrl,
                      onCopy: () => _copyUrl(context, appState.serverUrl),
                      onShare: () => _shareUrl(appState.serverUrl),
                    )
                        .animate(delay: 100.ms)
                        .fadeIn(duration: 400.ms)
                        .slideY(begin: 0.05, end: 0),

                    const SizedBox(height: 32),

                    // Instructions
                    const InstructionSteps()
                        .animate(delay: 200.ms)
                        .fadeIn(duration: 400.ms),

                    const SizedBox(height: 20),

                    _PhoneToPcCard(onPickFile: _addFileForPcDownload)
                        .animate(delay: 250.ms)
                        .fadeIn(duration: 400.ms),

                    const SizedBox(height: 32),

                    // Live activity preview
                    if (appState.transfers.isNotEmpty) ...[
                      _RecentActivity(appState: appState)
                          .animate(delay: 300.ms)
                          .fadeIn(duration: 400.ms),
                      const SizedBox(height: 32),
                    ],

                    // Stop sharing button
                    _StopButton(onPressed: _stopServer)
                        .animate(delay: 400.ms)
                        .fadeIn(duration: 400.ms),

                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _copyUrl(BuildContext context, String url) {
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle_rounded,
                color: AppColors.accentGreen, size: 18),
            const SizedBox(width: 10),
            const Text('URL copied to clipboard'),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _shareUrl(String url) {
    Share.share(
      'Open this link in your computer browser to transfer files:\n\n$url',
      subject: 'EasyShare — Transfer Files',
    );
  }
}

class _PhoneToPcCard extends StatelessWidget {
  final VoidCallback onPickFile;

  const _PhoneToPcCard({required this.onPickFile});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.download_rounded, color: AppColors.accentGreen, size: 22),
              const SizedBox(width: 10),
              Text(
                'Phone → computer',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'On your PC, open the URL and use “Files on this phone” to download. Or pick a file here to add it to that list.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onPickFile,
              icon: Icon(Icons.add_rounded, color: AppColors.accent, size: 20),
              label: Text(
                'Add file from phone',
                style: TextStyle(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                side: BorderSide(color: AppColors.accent.withValues(alpha: 0.5)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentActivity extends StatelessWidget {
  final AppState appState;

  const _RecentActivity({required this.appState});

  @override
  Widget build(BuildContext context) {
    final recent = appState.transfers.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Files',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TransfersScreen()),
              ),
              child: Text(
                'See all',
                style: TextStyle(
                  color: AppColors.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...recent.map((f) => Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.accentGlow,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(f.typeIcon, style: const TextStyle(fontSize: 18)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      f.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      f.formattedSize,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: f.status == TransferStatus.completed
                      ? AppColors.success
                      : AppColors.warning,
                ),
              ),
            ],
          ),
        )),
      ],
    );
  }
}

class _StopButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _StopButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.stop_circle_outlined,
                  color: AppColors.error, size: 20),
              const SizedBox(width: 8),
              Text(
                'Stop Sharing',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.error,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

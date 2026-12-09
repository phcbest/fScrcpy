import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_typography.dart';
import '../../app/providers.dart';
import '../../core/scrcpy/mirror_driver.dart';

class MirrorSessionsDialog extends ConsumerWidget {
  const MirrorSessionsDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionsMap = ref.watch(mirrorSessionsProvider);
    final notifier = ref.read(mirrorSessionsProvider.notifier);
    final sessions = sessionsMap.values.toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    final hasActive = sessions.any((s) => s.isActive);
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.terminal_rounded),
          const SizedBox(width: 10),
          const Text('投屏会话与实时日志'),
          const Spacer(),
          if (hasActive)
            TextButton.icon(
              onPressed: () => notifier.stopAllSessions(),
              icon: const Icon(Icons.stop_circle_outlined, size: 18),
              label: const Text('停止全部'),
            ),
        ],
      ),
      content: SizedBox(
        width: 680,
        height: 440,
        child: sessions.isEmpty
            ? Center(
                child: Text(
                  '暂无投屏会话记录',
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
              )
            : ListView.separated(
                itemCount: sessions.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final s = sessions[index];
                  final stateColor = switch (s.state) {
                    MirrorSessionState.running => Colors.green,
                    MirrorSessionState.starting => Colors.orange,
                    MirrorSessionState.failed => colorScheme.error,
                    _ => colorScheme.onSurfaceVariant,
                  };

                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: colorScheme.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: stateColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${s.deviceName} (${s.deviceSerial})',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              s.state.name.toUpperCase(),
                              style: TextStyle(
                                fontSize: 11,
                                color: stateColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (s.pid != null) ...[
                              const SizedBox(width: 8),
                              Text(
                                'PID ${s.pid}',
                                style: AppTypography.mono(
                                  context,
                                  fontSize: 11.5,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            const Spacer(),
                            if (s.isActive)
                              TextButton(
                                onPressed: () =>
                                    notifier.stopSession(s.sessionId),
                                child: const Text('停止'),
                              )
                            else
                              IconButton(
                                tooltip: '清除记录',
                                icon: const Icon(Icons.close, size: 16),
                                onPressed: () =>
                                    notifier.dismissSession(s.sessionId),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          constraints: const BoxConstraints(maxHeight: 140),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: SingleChildScrollView(
                            child: SelectableText(
                              s.logs.join('\n'),
                              style: AppTypography.mono(
                                context,
                                fontSize: 11.5,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('关闭'),
        ),
      ],
    );
  }
}

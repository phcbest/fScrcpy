import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_localizations.dart';
import '../../app/app_typography.dart';
import '../../app/providers.dart';
import '../../core/bridge/studio_plugin_installer.dart';

/// Opens the interactive Android Studio Companion Plugin status & one-click
/// installer guide dialog.
Future<void> showStudioCompanionDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const StudioCompanionDialog(),
  );
}

class StudioCompanionDialog extends ConsumerStatefulWidget {
  const StudioCompanionDialog({super.key});

  @override
  ConsumerState<StudioCompanionDialog> createState() =>
      _StudioCompanionDialogState();
}

class _StudioCompanionDialogState extends ConsumerState<StudioCompanionDialog> {
  bool _scanning = true;
  bool _installing = false;
  bool _exporting = false;
  bool _showInstallerWhenConnected = false;
  String? _bundledVersion;
  List<StudioPluginTarget> _targets = const <StudioPluginTarget>[];
  final Set<String> _selectedIds = <String>{};
  List<StudioPluginInstallOutcome> _lastOutcomes =
      const <StudioPluginInstallOutcome>[];
  String? _statusBanner;
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    unawaited(_scanTargets(resetSelection: true));
  }

  Future<void> _scanTargets({bool resetSelection = false}) async {
    setState(() => _scanning = true);
    try {
      final installer = ref.read(studioPluginInstallerProvider);
      final bundledVer = _bundledVersion ??
          await installer.resolveBundledPluginVersion();
      final found = await installer.discoverTargets();
      if (!mounted) return;
      setState(() {
        _bundledVersion = bundledVer;
        _targets = found;
        _scanning = false;
        if (resetSelection || _selectedIds.isEmpty) {
          _selectedIds.clear();
          final pending = found
              .where((t) => !t.isUpToDate(bundledVer))
              .toList();
          if (pending.isNotEmpty) {
            _selectedIds.addAll(pending.map((t) => t.id));
          } else if (found.isNotEmpty) {
            _selectedIds.add(found.first.id);
          }
        } else {
          final validIds = found.map((t) => t.id).toSet();
          _selectedIds.removeWhere((id) => !validIds.contains(id));
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _scanning = false;
        _statusIsError = true;
        _statusBanner = e.toString();
      });
    }
  }

  Future<void> _installSelected() async {
    final s = AppStrings.of(context);
    final chosen =
        _targets.where((t) => _selectedIds.contains(t.id)).toList();
    if (chosen.isEmpty) return;

    setState(() {
      _installing = true;
      _statusBanner = null;
      _statusIsError = false;
      _lastOutcomes = const <StudioPluginInstallOutcome>[];
    });

    try {
      final installer = ref.read(studioPluginInstallerProvider);
      final bundledVer = _bundledVersion ??
          await installer.resolveBundledPluginVersion();
      final outcomes = await installer.installToTargets(chosen);
      if (!mounted) return;
      final succeeded = outcomes.where((o) => o.ok).toList();
      final failed = outcomes.where((o) => !o.ok).toList();
      final anyReEnabled =
          succeeded.any((o) => o.reEnabledFromDisabledList);
      final anyLocked = failed.any((o) => o.lockedByRunningIde);

      String banner;
      if (failed.isEmpty) {
        final names = succeeded.map((o) => o.target.displayName).join(', ');
        banner = anyReEnabled
            ? s.t.bridgeInstalledSuccessReEnabled(bundledVer, names)
            : s.t.bridgeInstalledSuccess(bundledVer, names);
      } else if (succeeded.isNotEmpty) {
        banner = anyLocked
            ? s.t.bridgeInstalledPartialLocked(succeeded.length, outcomes.length)
            : s.t.bridgeInstalledPartialError(
                succeeded.length,
                outcomes.length,
                failed.first.message,
              );
      } else {
        banner = anyLocked
            ? (s.t.bridgeDialogCouldNotOverwritePluginWhile)
            : failed.first.message;
      }

      setState(() {
        _installing = false;
        _lastOutcomes = outcomes;
        _statusIsError = failed.isNotEmpty;
        _statusBanner = banner;
      });
      await _scanTargets(resetSelection: false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _installing = false;
        _statusIsError = true;
        _statusBanner = s.t.bridgeDialogOneClickInstallFailed(e);
      });
    }
  }

  Future<void> _uninstallTarget(StudioPluginTarget target) async {
    final s = AppStrings.of(context);
    setState(() {
      _installing = true;
      _statusBanner = null;
      _statusIsError = false;
    });
    try {
      final installer = ref.read(studioPluginInstallerProvider);
      final outcome = await installer.uninstallFromTarget(target);
      if (!mounted) return;
      setState(() {
        _installing = false;
        _statusIsError = !outcome.ok;
        _statusBanner = outcome.ok
            ? (s.t.bridgeDialogRemovedPluginFromRestartAndroid(target.displayName))
            : (outcome.lockedByRunningIde
                ? (s.t.bridgeDialogCannotUninstallWhileIsRunning(target.displayName))
                : outcome.message);
      });
      await _scanTargets(resetSelection: false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _installing = false;
        _statusIsError = true;
        _statusBanner = e.toString();
      });
    }
  }

  Future<void> _exportZip() async {
    final s = AppStrings.of(context);
    setState(() => _exporting = true);
    try {
      final installer = ref.read(studioPluginInstallerProvider);
      final bundledVer = _bundledVersion ??
          await installer.resolveBundledPluginVersion();
      final saveLoc = await getSaveLocation(
        suggestedName:
            StudioPluginInstaller.defaultExportFileNameFor(bundledVer),
        acceptedTypeGroups: const <XTypeGroup>[
          XTypeGroup(label: 'ZIP Archive', extensions: <String>['zip']),
        ],
      );
      if (saveLoc == null || saveLoc.path.isEmpty) {
        if (mounted) setState(() => _exporting = false);
        return;
      }
      final file = await installer.exportPluginZip(saveLoc.path);
      if (!mounted) return;
      setState(() {
        _exporting = false;
        _statusIsError = false;
        _statusBanner = s.t.bridgeDialogExportedPluginZipToIn(file.path);
      });
      unawaited(installer.openPathInFileManager(file.path));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _exporting = false;
        _statusIsError = true;
        _statusBanner = s.t.bridgeDialogExportFailed(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    final bridge = ref.watch(companionBridgeProvider);
    final env = ref.watch(environmentStatusProvider).value;
    final client = bridge.primaryClient;
    final focused = bridge.focusedProject;
    final studioAdb = client?.adbPath;
    final currentAdb = env?.adb.path;
    final canAlignAdb = studioAdb != null &&
        studioAdb.isNotEmpty &&
        studioAdb.toLowerCase() != (currentAdb ?? '').toLowerCase();

    final bundledVer = _bundledVersion ?? '';
    final anyInstalled = _targets.any((t) => t.isInstalled);
    final allSelectedUpToDate = bundledVer.isNotEmpty &&
        _selectedIds.isNotEmpty &&
        _targets
            .where((t) => _selectedIds.contains(t.id))
            .every((t) => t.isUpToDate(bundledVer));
    final showInstallWizard =
        !bridge.isIdeConnected || _showInstallerWhenConnected;

    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(22, 18, 16, 10),
      contentPadding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
      title: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: bridge.isIdeConnected
                  ? cs.primaryContainer
                  : cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              Icons.hub_rounded,
              size: 18,
              color:
                  bridge.isIdeConnected ? cs.primary : cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t.bridgeDialogAndroidStudioCompanion,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  bridge.isIdeConnected
                      ? s.t.bridgeDialogConnectedToWs1270(
                          client!.ideName,
                          client.ideVersion,
                          bridge.port ?? 0,
                        )
                      : (bundledVer.isNotEmpty
                          ? s.t.bridgeLocalReadyWithBundled(
                              '${bridge.port ?? "-"}',
                              bundledVer,
                            )
                          : s.t.bridgeLocalReady('${bridge.port ?? "-"}')),
                  style: AppTypography.mono(
                    context,
                    fontSize: 11,
                    color: bridge.isIdeConnected
                        ? cs.primary
                        : cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: s.t.bridgeDialogRescanAndroidStudio,
            onPressed: _scanning || _installing
                ? null
                : () => _scanTargets(resetSelection: false),
            icon: _scanning
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded, size: 19),
          ),
        ],
      ),
      content: SizedBox(
        width: 580,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 540),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (bridge.isIdeConnected) ...[
                  _buildConnectedProjectsSection(
                    context,
                    s,
                    cs,
                    client!,
                    focused,
                    canAlignAdb: canAlignAdb,
                    studioAdb: studioAdb,
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(
                      () => _showInstallerWhenConnected =
                          !_showInstallerWhenConnected,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _showInstallerWhenConnected
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                            size: 18,
                            color: cs.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            s.t.bridgeDialogPluginInstallationMultiIdeManagement,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: cs.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (showInstallWizard) ...[
                  if (bridge.isIdeConnected) const SizedBox(height: 6),
                  _buildInstallWizard(
                    context,
                    s,
                    cs,
                    isConnected: bridge.isIdeConnected,
                    anyInstalled: anyInstalled,
                    allSelectedUpToDate: allSelectedUpToDate,
                  ),
                ],
                if (_statusBanner != null) ...[
                  const SizedBox(height: 12),
                  _buildStatusBanner(context, cs),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        OutlinedButton.icon(
          onPressed: _exporting || _installing ? null : _exportZip,
          icon: _exporting
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.archive_outlined, size: 16),
          label: Text(
            s.t.bridgeDialogExportPluginZip,
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.close),
        ),
      ],
    );
  }

  Widget _buildConnectedProjectsSection(
    BuildContext context,
    AppStrings s,
    ColorScheme cs,
    dynamic client,
    dynamic focused, {
    required bool canAlignAdb,
    required String? studioAdb,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.t.bridgeDialogOpenProjects(client.projects.length),
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
        ),
        const SizedBox(height: 6),
        for (final proj in client.projects)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Material(
              color: proj.focused
                  ? cs.primaryContainer.withValues(alpha: 0.35)
                  : cs.surfaceContainerLowest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(
                  color: proj.focused ? cs.primary : cs.outlineVariant,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (proj.focused) ...[
                          Icon(
                            Icons.radio_button_checked_rounded,
                            size: 13,
                            color: cs.primary,
                          ),
                          const SizedBox(width: 5),
                        ],
                        Expanded(
                          child: Text(
                            proj.name as String,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        if (proj.gitBranch != null)
                          Text(
                            '${proj.gitBranch}${proj.gitCommit != null ? " · ${proj.gitCommit}" : ""}',
                            style: AppTypography.mono(
                              context,
                              fontSize: 11,
                              color: cs.primary,
                            ),
                          ),
                      ],
                    ),
                    if ((proj.applicationIds as List<String>).isNotEmpty ||
                        proj.activeVariant != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        [
                          if (proj.activeVariant != null)
                            'Variant: ${proj.activeVariant}',
                          if ((proj.applicationIds as List<String>).isNotEmpty)
                            'AppId: ${(proj.applicationIds as List<String>).join(", ")}',
                        ].join('  ·  '),
                        style: AppTypography.mono(
                          context,
                          fontSize: 11,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        if (canAlignAdb && studioAdb != null) ...[
          const SizedBox(height: 6),
          FilledButton.tonalIcon(
            onPressed: () async {
              final curScrcpy = ref
                      .read(appSettingsProvider)
                      .value
                      ?.customScrcpyPath ??
                  '';
              await ref.read(appSettingsProvider.notifier).setBinaryPaths(
                    adbPath: studioAdb,
                    scrcpyPath: curScrcpy,
                  );
              await ref.read(environmentStatusProvider.notifier).refresh();
              ref.read(deviceRegistryProvider.notifier).reconnectTracker();
              if (!context.mounted) return;
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    s.t.bridgeDialogAlignedWithAndroidStudioAdb(studioAdb),
                  ),
                ),
              );
            },
            icon: const Icon(Icons.link_rounded, size: 16),
            label: Text(
              s.t.bridgeAlignAsAdb(focused?.name ?? 'SDK'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildInstallWizard(
    BuildContext context,
    AppStrings s,
    ColorScheme cs, {
    required bool isConnected,
    required bool anyInstalled,
    required bool allSelectedUpToDate,
  }) {
    final installedJustNow =
        _lastOutcomes.isNotEmpty && _lastOutcomes.any((o) => o.ok);
    final step1Done = _targets.isNotEmpty;
    final step2Done = anyInstalled || installedJustNow;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Capabilities preview chips
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _CapabilityChip(
              icon: Icons.cast_connected_rounded,
              label: s.t.bridgeDialog1ClickMirror,
            ),
            _CapabilityChip(
              icon: Icons.bolt_rounded,
              label: s.t.bridgeDialogGutterActivityDeeplink,
            ),
            _CapabilityChip(
              icon: Icons.code_rounded,
              label: s.t.bridgeDialogPsiJumpToSource,
            ),
            _CapabilityChip(
              icon: Icons.bug_report_outlined,
              label: s.t.bridgeDialogAttachDebugger,
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Step 1: Auto-discovered Android Studio instances
        _StepHeader(
          stepNumber: 1,
          completed: step1Done,
          title: s.t.bridgeDialogDetectedLocalAndroidStudio,
          subtitle: s.t.bridgeDialogSelectTargetIdeVersionS,
        ),
        const SizedBox(height: 8),
        if (_scanning && _targets.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          )
        else if (_targets.isEmpty)
          Material(
            color: cs.surfaceContainerLowest,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(color: cs.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                s.t.bridgeDialogNoStandardAndroidStudioConfig,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          Column(
            children: [
              for (final target in _targets)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: _StudioTargetRow(
                    target: target,
                    bundledVersion: _bundledVersion,
                    selected: _selectedIds.contains(target.id),
                    busy: _installing,
                    onToggle: (checked) {
                      setState(() {
                        if (checked) {
                          _selectedIds.add(target.id);
                        } else {
                          _selectedIds.remove(target.id);
                        }
                      });
                    },
                    onOpenDir: () => unawaited(
                      ref
                          .read(studioPluginInstallerProvider)
                          .openPathInFileManager(target.pluginsDir),
                    ),
                    onUninstall: target.isInstalled
                        ? () => _uninstallTarget(target)
                        : null,
                  ),
                ),
            ],
          ),

        const SizedBox(height: 12),

        // Step 2: One-click install action
        _StepHeader(
          stepNumber: 2,
          completed: step2Done,
          title: s.t.bridgeDialogOneClickInstall,
          subtitle: s.t.bridgeDialogExtractsFscrcpyAndroidStudioCompanion,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            FilledButton.icon(
              onPressed: _targets.isEmpty ||
                      _selectedIds.isEmpty ||
                      _installing
                  ? null
                  : _installSelected,
              icon: _installing
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      allSelectedUpToDate
                          ? Icons.system_update_alt_rounded
                          : Icons.download_done_rounded,
                      size: 17,
                    ),
              label: Text(
                allSelectedUpToDate
                    ? (s.t.bridgeDialogReinstallRepair(_selectedIds.length))
                    : (s.t.bridgeDialogOneClickInstallToAndroid(_selectedIds.length)),
              ),
            ),
            if (_targets.length > 1) ...[
              const SizedBox(width: 8),
              TextButton(
                onPressed: _installing
                    ? null
                    : () {
                        setState(() {
                          if (_selectedIds.length == _targets.length) {
                            _selectedIds.clear();
                          } else {
                            _selectedIds
                              ..clear()
                              ..addAll(_targets.map((t) => t.id));
                          }
                        });
                      },
                child: Text(
                  _selectedIds.length == _targets.length
                      ? (s.t.bridgeDialogDeselectAll)
                      : (s.t.bridgeDialogSelectAll),
                ),
              ),
            ],
          ],
        ),

        const SizedBox(height: 12),

        // Step 3: Restart Android Studio
        _StepHeader(
          stepNumber: 3,
          completed: isConnected,
          title: s.t.bridgeDialogRestartAndroidStudioToAuto,
          subtitle: isConnected
              ? (s.t.bridgeDialogConnectedSwitchBetweenMultipleAndroid)
              : (s.t.bridgeDialogAfterRestartingAndroidStudioThis),
        ),
      ],
    );
  }

  Widget _buildStatusBanner(BuildContext context, ColorScheme cs) {
    final bg = _statusIsError
        ? cs.errorContainer
        : cs.primaryContainer.withValues(alpha: 0.55);
    final fg = _statusIsError ? cs.onErrorContainer : cs.onPrimaryContainer;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: _statusIsError
              ? cs.error.withValues(alpha: 0.4)
              : cs.primary.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _statusIsError
                ? Icons.warning_amber_rounded
                : Icons.check_circle_outline_rounded,
            size: 17,
            color: fg,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _statusBanner!,
              style: TextStyle(fontSize: 12, height: 1.4, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({
    required this.stepNumber,
    required this.completed,
    required this.title,
    required this.subtitle,
  });

  final int stepNumber;
  final bool completed;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          margin: const EdgeInsets.only(top: 1),
          decoration: BoxDecoration(
            color: completed ? cs.primary : cs.surfaceContainerHighest,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: completed
              ? Icon(Icons.check_rounded, size: 14, color: cs.onPrimary)
              : Text(
                  '$stepNumber',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurfaceVariant,
                  ),
                ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.35,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StudioTargetRow extends StatelessWidget {
  const _StudioTargetRow({
    required this.target,
    required this.bundledVersion,
    required this.selected,
    required this.busy,
    required this.onToggle,
    required this.onOpenDir,
    required this.onUninstall,
  });

  final StudioPluginTarget target;
  final String? bundledVersion;
  final bool selected;
  final bool busy;
  final ValueChanged<bool> onToggle;
  final VoidCallback onOpenDir;
  final VoidCallback? onUninstall;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final upToDate = bundledVersion != null &&
        bundledVersion!.isNotEmpty &&
        target.isUpToDate(bundledVersion!);

    final (Color pillBg, Color pillFg, String pillLabel) =
        target.isDisabledInConfig
            ? (
                cs.errorContainer,
                cs.onErrorContainer,
                s.t.bridgeDialogDisabledInIde,
              )
            : upToDate
                ? (
                    isDark
                        ? const Color(0xFF143524)
                        : const Color(0xFFDCFCE7),
                    isDark
                        ? const Color(0xFF86EFAC)
                        : const Color(0xFF166534),
                    s.t.bridgeDialogInstalledV(target.installedVersion ?? ''),
                  )
                : target.isInstalled
                    ? (
                        cs.tertiaryContainer,
                        cs.onTertiaryContainer,
                        s.t.bridgeUpdateAvailableOld(
                          target.installedVersion ??
                              s.t.bridgeOldVersionFallback,
                        ),
                      )
                    : (
                        cs.surfaceContainerHighest,
                        cs.onSurfaceVariant,
                        s.t.coreNotInstalled,
                      );

    return Material(
      color: selected
          ? cs.primaryContainer.withValues(alpha: 0.25)
          : cs.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: selected ? cs.primary.withValues(alpha: 0.65) : cs.outlineVariant,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: busy ? null : () => onToggle(!selected),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Checkbox(
                value: selected,
                visualDensity: VisualDensity.compact,
                onChanged: busy ? null : (v) => onToggle(v ?? false),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            target.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: pillBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            pillLabel,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: pillFg,
                            ),
                          ),
                        ),
                        if (target.isStudioRunning) ...[
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: cs.secondaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              s.t.bridgeDialogRunning,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: cs.onSecondaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      target.pluginsDir,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.mono(
                        context,
                        fontSize: 10.5,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: s.t.bridgeDialogOpenPluginsFolder,
                visualDensity: VisualDensity.compact,
                onPressed: onOpenDir,
                icon: Icon(
                  Icons.folder_open_rounded,
                  size: 16,
                  color: cs.onSurfaceVariant,
                ),
              ),
              if (onUninstall != null)
                IconButton(
                  tooltip: s.t.bridgeDialogUninstallPlugin,
                  visualDensity: VisualDensity.compact,
                  onPressed: busy ? null : onUninstall,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 16,
                    color: cs.error,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CapabilityChip extends StatelessWidget {
  const _CapabilityChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: cs.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: cs.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

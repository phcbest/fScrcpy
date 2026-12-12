import 'package:flutter/material.dart';

import '../../app/app_localizations.dart';

/// User selection returned by [CloseActionDialog].
enum CloseActionChoice {
  minimize,
  exit,
}

class CloseActionResult {
  const CloseActionResult({
    required this.choice,
    required this.remember,
  });

  final CloseActionChoice choice;
  final bool remember;
}

/// Interactive panel shown when closing the main window under `ask` policy.
class CloseActionDialog extends StatefulWidget {
  const CloseActionDialog({
    super.key,
    required this.activeMirrorCount,
  });

  final int activeMirrorCount;

  @override
  State<CloseActionDialog> createState() => _CloseActionDialogState();
}

class _CloseActionDialogState extends State<CloseActionDialog> {
  CloseActionChoice _selected = CloseActionChoice.minimize;
  bool _remember = false;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.power_settings_new_rounded, color: colorScheme.primary),
          const SizedBox(width: 10),
          Text(s.closeDialogTitle),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.closeDialogBody(widget.activeMirrorCount),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 14),
            _ChoiceCard(
              icon: Icons.minimize_rounded,
              title: s.minimizeOptionTitle,
              subtitle: s.minimizeOptionSubtitle,
              selected: _selected == CloseActionChoice.minimize,
              onTap: () =>
                  setState(() => _selected = CloseActionChoice.minimize),
            ),
            const SizedBox(height: 10),
            _ChoiceCard(
              icon: Icons.exit_to_app_rounded,
              title: s.exitOptionTitle,
              subtitle: s.exitOptionSubtitle,
              isDanger: true,
              selected: _selected == CloseActionChoice.exit,
              onTap: () => setState(() => _selected = CloseActionChoice.exit),
            ),
            const SizedBox(height: 12),
            InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => setState(() => _remember = !_remember),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Checkbox(
                      value: _remember,
                      visualDensity: VisualDensity.compact,
                      onChanged: (v) => setState(() => _remember = v ?? false),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        s.rememberChoice,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
        FilledButton(
          style: _selected == CloseActionChoice.exit
              ? FilledButton.styleFrom(
                  backgroundColor: colorScheme.error,
                  foregroundColor: colorScheme.onError,
                )
              : null,
          onPressed: () {
            Navigator.of(context).pop(
              CloseActionResult(choice: _selected, remember: _remember),
            );
          },
          child: Text(
            _selected == CloseActionChoice.minimize
                ? s.minimizeOptionTitle
                : s.exitOptionTitle,
          ),
        ),
      ],
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.isDanger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final accent = isDanger ? colorScheme.error : colorScheme.primary;

    return Material(
      color: selected
          ? accent.withValues(alpha: 0.10)
          : colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              width: selected ? 1.5 : 1,
              color: selected ? accent : colorScheme.outlineVariant,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: selected ? accent : colorScheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                size: 18,
                color: selected ? accent : colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_settings.dart';
import '../theme/dapur_theme.dart';

/// Opens Display & App Settings as a centered dialog on tablet/desktop
/// (closable with Escape) or as a bottom sheet on mobile.
Future<void> showDapurSettingsSheet(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  if (width >= DapurBreakpoints.tablet) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: const DapurSettingsContent(),
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => const DapurSettingsContent(),
  );
}

class DapurSettingsContent extends StatelessWidget {
  const DapurSettingsContent({super.key});

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).pop(),
      },
      child: Focus(
        autofocus: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Display & Preferences',
                    style: DapurTheme.display(context, size: 22),
                  ),
                ),
                IconButton(
                  tooltip: 'Close settings',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, color: context.ink),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Theme selector
            Text(
              'Color theme',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: context.ink,
              ),
            ),
            const SizedBox(height: 8),
            ValueListenableBuilder<bool>(
              valueListenable: AppSettings.darkMode,
              builder: (context, isDark, _) => SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.wb_sunny_outlined, size: 18),
                      label: Text('Coconut Light'),
                    ),
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.nights_stay_outlined, size: 18),
                      label: Text('Kuali Dark'),
                    ),
                  ],
                  selected: {isDark},
                  onSelectionChanged: (s) => AppSettings.darkMode.value = s.first,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Text size
            ValueListenableBuilder<double>(
              valueListenable: AppSettings.fontSize,
              builder: (context, size, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Reading text size (${size.round()} pt)',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: context.ink,
                        ),
                      ),
                      if (size.round() != 16)
                        TextButton(
                          onPressed: () => AppSettings.fontSize.value = 16.0,
                          child: const Text('Reset to 16'),
                        ),
                    ],
                  ),
                  Row(
                    children: [
                      Text('A',
                          style: TextStyle(fontSize: 13, color: context.mutedInk)),
                      Expanded(
                        child: Slider(
                          value: size,
                          min: 13,
                          max: 22,
                          divisions: 9,
                          activeColor: DapurColors.terracotta,
                          label: '${size.round()} pt',
                          onChanged: (v) => AppSettings.fontSize.value = v,
                        ),
                      ),
                      Text('A',
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: context.ink)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Search card density
            Text(
              'Catalog card view',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: context.ink,
              ),
            ),
            const SizedBox(height: 8),
            ValueListenableBuilder<bool>(
              valueListenable: AppSettings.gridLayout,
              builder: (context, grid, _) => SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.grid_view_rounded, size: 18),
                      label: Text('Photo Grid'),
                    ),
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.view_agenda_outlined, size: 18),
                      label: Text('Compact List'),
                    ),
                  ],
                  selected: {grid},
                  onSelectionChanged: (s) =>
                      AppSettings.gridLayout.value = s.first,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Divider(color: context.hairline, height: 1),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'GoRendang',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: context.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Malaysian home cooking notebook · v2.0',
                        style: TextStyle(fontSize: 12, color: context.mutedInk),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () => showLicensePage(
                    context: context,
                    applicationName: 'GoRendang',
                    applicationVersion: '2.0.0',
                  ),
                  child: const Text('View licenses'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
      ),
    );
  }
}

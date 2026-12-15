import 'package:flutter/material.dart';
import '../app_settings.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({Key? key}) : super(key: key);

  Widget _section(BuildContext context, IconData icon, String title) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: onSurface, size: 20),
          const SizedBox(width: 8),
          Text(title,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: onSurface)),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, {required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Settings',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: onSurface)),
            const SizedBox(height: 16),

            _section(context, Icons.visibility_outlined, 'Appearance & Display'),
            _card(
              context,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ValueListenableBuilder<double>(
                    valueListenable: AppSettings.fontSize,
                    builder: (context, size, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Text size (${size.round()})',
                            style: const TextStyle(fontWeight: FontWeight.w500)),
                        Row(
                          children: [
                            const Text('A', style: TextStyle(fontSize: 12)),
                            Expanded(
                              child: Slider(
                                value: size,
                                min: 12,
                                max: 22,
                                divisions: 5,
                                activeColor: const Color(brandColor),
                                label: size.round().toString(),
                                onChanged: (v) => AppSettings.fontSize.value = v,
                              ),
                            ),
                            const Text('A', style: TextStyle(fontSize: 20)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Search results layout',
                      style: TextStyle(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  ValueListenableBuilder<bool>(
                    valueListenable: AppSettings.gridLayout,
                    builder: (context, grid, _) => SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                            value: true, icon: Icon(Icons.grid_view), label: Text('Grid')),
                        ButtonSegment(
                            value: false, icon: Icon(Icons.view_list), label: Text('List')),
                      ],
                      selected: {grid},
                      onSelectionChanged: (s) => AppSettings.gridLayout.value = s.first,
                      style: SegmentedButton.styleFrom(
                        selectedBackgroundColor: const Color(0xFFF1DFCF),
                        selectedForegroundColor: const Color(0xFF8B4A1C),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ValueListenableBuilder<bool>(
                    valueListenable: AppSettings.darkMode,
                    builder: (context, isDark, _) => SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Dark mode'),
                      value: isDark,
                      activeThumbColor: const Color(brandColor),
                      onChanged: (v) => AppSettings.darkMode.value = v,
                    ),
                  ),
                ],
              ),
            ),

            _section(context, Icons.help_outline, 'Help & Info'),
            _card(
              context,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('About the app'),
                trailing: const Icon(Icons.chevron_right, color: Color(brandColor)),
                onTap: () => showAboutDialog(
                  context: context,
                  applicationName: 'GoRendang',
                  applicationVersion: '1.0.0',
                  applicationLegalese: 'Malaysian home recipes, made simple.',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

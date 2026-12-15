import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../providers/app_state_provider.dart';

/// Application settings screen supporting Dark/Light theme switching, streaming preferences,
/// notification options, and app info.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _defaultQuality = 'Auto (Best Available)';
  bool _wifiOnlyDownloads = true;
  bool _autoPlayNext = true;
  bool _pushNotifications = true;

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          children: [
            const _SectionLabel('APPEARANCE'),
            _SettingsCard(
              children: [
                SwitchListTile.adaptive(
                  title: const Text('Dark Mode'),
                  subtitle: const Text(
                    'Light mode is enabled by default. Toggle on for dark cinema mode.',
                  ),
                  value: appState.isDarkMode,
                  activeThumbColor: AppColors.primaryAccent,
                  onChanged: (v) => appState.toggleThemeMode(v),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const _SectionLabel('STREAMING & PLAYBACK'),
            _SettingsCard(
              children: [
                ListTile(
                  title: const Text('Default Streaming Quality'),
                  subtitle: Text(_defaultQuality),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _pickQuality(context),
                ),
                const Divider(height: 1),
                SwitchListTile.adaptive(
                  title: const Text('Auto-Play Recommendations'),
                  subtitle: const Text(
                    'Automatically queue similar movies after playback ends.',
                  ),
                  value: _autoPlayNext,
                  activeThumbColor: AppColors.primaryAccent,
                  onChanged: (v) => setState(() => _autoPlayNext = v),
                ),
                const Divider(height: 1),
                SwitchListTile.adaptive(
                  title: const Text('Download on Wi-Fi Only'),
                  subtitle: const Text('Save mobile data when saving movies.'),
                  value: _wifiOnlyDownloads,
                  activeThumbColor: AppColors.primaryAccent,
                  onChanged: (v) => setState(() => _wifiOnlyDownloads = v),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const _SectionLabel('NOTIFICATIONS'),
            _SettingsCard(
              children: [
                SwitchListTile.adaptive(
                  title: const Text('Push Notifications'),
                  subtitle: const Text(
                    'New releases, subscription updates, and promotions.',
                  ),
                  value: _pushNotifications,
                  activeThumbColor: AppColors.primaryAccent,
                  onChanged: (v) => setState(() => _pushNotifications = v),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const _SectionLabel('ABOUT'),
            _SettingsCard(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text('App Version'),
                  trailing: Text(
                    'INDIYAFLIX v1.0.0',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _pickQuality(BuildContext context) {
    const options = [
      'Auto (Best Available)',
      '4K Ultra HD',
      '1080p Full HD',
      '720p HD (Data Saver)',
      '360p (Low Data)',
    ];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: options
              .map(
                (o) => ListTile(
                  title: Text(o),
                  trailing: _defaultQuality == o
                      ? const Icon(
                          Icons.check_rounded,
                          color: AppColors.primaryAccent,
                        )
                      : null,
                  onTap: () {
                    setState(() => _defaultQuality = o);
                    Navigator.of(ctx).pop();
                  },
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        side: BorderSide(color: theme.colorScheme.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

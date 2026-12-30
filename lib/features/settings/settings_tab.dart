import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/services/backup.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/theme/app_theme.dart';
import '../../core/di/service_locator.dart';
import '../../core/services/playlist_service.dart';
import 'equalizer_screen.dart';
import 'listening_screen.dart';

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  Future<void> _run(Future<String?> Function() action) async {
    String? result;
    try {
      result = await action();
    } catch (e) {
      result = 'Could not complete the action. Check the file or connection.';
    }
    if (mounted && result != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result)));
    }
  }

  Future<String?> _updates() async {
    final res = await http
        .get(
          Uri.https(
            'api.github.com',
            '/repos/Rakesh-Manthri/Vinandi/releases/latest',
          ),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode == 404) return 'No stable releases yet';
    if (res.statusCode != 200) throw const FormatException();
    final data = jsonDecode(res.body);
    final current = (await PackageInfo.fromPlatform()).version
        .split('.')
        .map(int.parse)
        .toList();
    final next = (data['tag_name'] as String)
        .replaceFirst(RegExp('^v'), '')
        .split('.')
        .map(int.parse)
        .toList();
    for (int i = 0; i < 3; i++) {
      if (next[i] < current[i]) break;
      if (next[i] > current[i]) {
        await launchUrl(
          Uri.parse(data['html_url']),
          mode: LaunchMode.externalApplication,
        );
        return null;
      }
    }
    return 'Vinandi is up to date';
  }

  Future<String?> _relink() async {
    final tracks = {
      for (final t in [
        ...settings.favoritesNotifier.value,
        ...settings.historyNotifier.value,
        ...settings.playlistsNotifier.value.values.expand((v) => v),
      ])
        if (t.url.startsWith('/') || t.url.startsWith('content:')) t.id: t,
    };
    if (tracks.isEmpty) return 'No local tracks to relink';
    final id = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => ListView(
        children: [
          for (final t in tracks.values)
            ListTile(
              title: Text(t.title),
              subtitle: Text(t.url),
              onTap: () => Navigator.pop(context, t.id),
            ),
        ],
      ),
    );
    if (id == null) return null;
    final path = (await FilePicker.pickFiles(
      type: FileType.audio,
    ))?.files.single.path;
    if (path == null) return null;
    final updated = await LibraryBackup.pickAudio(path);
    await LibraryBackup.restore(
      LibraryBackup.export(),
      relinkId: id,
      path: updated,
    );
    return 'Track relinked';
  }

  final settings = getIt<PlaylistService>();
  late final Future<PackageInfo> _info = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).colorScheme.onSurface;
    final subTextColor = textColor.withValues(alpha: 0.6);
    final mutedTextColor = textColor.withValues(alpha: 0.68);
    final iconColor = textColor.withValues(alpha: 0.85);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Settings',
            style: TextStyle(
              color: textColor,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              children: [
                _buildHeader('Appearance & Theme', subTextColor),
                const SizedBox(height: 12),
                _buildSwitchSetting(
                  title: 'Dark mode',
                  subtitle: 'Switch between light and dark themes',
                  value: isDark,
                  onChanged: (val) {
                    settings.setDarkTheme(val);
                    VinandiTheme.themeModeNotifier.value =
                        val ? ThemeMode.dark : ThemeMode.light;
                  },
                  icon: Icons.dark_mode_rounded,
                  textColor: textColor,
                  subTextColor: mutedTextColor,
                  iconColor: iconColor,
                  isDark: isDark,
                ),
                const SizedBox(height: 12),
                _buildSwitchSetting(
                  title: 'Animate background',
                  subtitle: 'Leave off to reduce battery use',
                  value: settings.animatedBackground.value,
                  onChanged: (val) => setState(() => settings.setAnimatedBackground(val)),
                  icon: Icons.gradient_rounded,
                  textColor: textColor,
                  subTextColor: mutedTextColor,
                  iconColor: iconColor,
                  isDark: isDark,
                ),
                if (settings.animatedBackground.value)
                  _buildSliderSetting(
                  title: 'Animation speed',
                  subtitle: 'Follows your device’s reduced motion setting',
                  value: settings.meshSpeed.value,
                  min: 0.1,
                  max: 3.0,
                  onChanged: (val) =>
                      setState(() => settings.setMeshSpeed(val)),
                  icon: Icons.speed_rounded,
                  textColor: textColor,
                  subTextColor: mutedTextColor,
                  iconColor: iconColor,
                ),
                const SizedBox(height: 24),
                _buildHeader('Audio Settings', subTextColor),
                SwitchListTile(
                  title: const Text('Local crossfade'),
                  subtitle: const Text('3 seconds for supported files at 1×'),
                  value: settings.crossfade.value,
                  onChanged: (value) =>
                      setState(() => settings.setCrossfade(value)),
                ),
                const SizedBox(height: 12),
                _buildClickableSetting(
                  title: 'Equalizer',
                  subtitle: 'Enable custom frequencies and gains',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const EqualizerScreen(),
                      ),
                    );
                  },
                  icon: Icons.equalizer_rounded,
                  textColor: textColor,
                  subTextColor: mutedTextColor,
                  iconColor: iconColor,
                  isDark: isDark,
                ),
                const SizedBox(height: 12),
                ValueListenableBuilder<String>(
                  valueListenable:
                      getIt<PlaylistService>().audioQualityNotifier,
                  builder: (context, audioQuality, child) {
                    return _buildDropdownSetting(
                      title: 'Audio Quality',
                      subtitle: 'Streaming bitrate for YouTube audio',
                      value: audioQuality,
                      options: PlaylistService.qualityOptions,
                      onChanged: (val) {
                        if (val != null) {
                          getIt<PlaylistService>().setAudioQuality(val);
                        }
                      },
                      icon: Icons.high_quality_rounded,
                      textColor: textColor,
                      subTextColor: mutedTextColor,
                      iconColor: iconColor,
                      isDark: isDark,
                    );
                  },
                ),
                const SizedBox(height: 12),
                ValueListenableBuilder<String>(
                  valueListenable:
                      getIt<PlaylistService>().thumbnailQualityNotifier,
                  builder: (context, thumbnailQuality, child) {
                    return _buildDropdownSetting(
                      title: 'Thumbnail Quality',
                      subtitle: 'Resolution for album art and images',
                      value: thumbnailQuality,
                      options: PlaylistService.qualityOptions,
                      onChanged: (val) {
                        if (val != null) {
                          getIt<PlaylistService>().setThumbnailQuality(val);
                        }
                      },
                      icon: Icons.image_rounded,
                      textColor: textColor,
                      subTextColor: mutedTextColor,
                      iconColor: iconColor,
                      isDark: isDark,
                    );
                  },
                ),
                const SizedBox(height: 12),
                ValueListenableBuilder<bool>(
                  valueListenable: getIt<PlaylistService>().autoplayNotifier,
                  builder: (context, autoplayEnabled, child) {
                    return _buildSwitchSetting(
                      title: 'Autoplay Similar Songs',
                      subtitle: 'Automatically play recommended related tracks',
                      value: autoplayEnabled,
                      onChanged: (val) =>
                          getIt<PlaylistService>().setAutoplay(val),
                      icon: Icons.recommend_rounded,
                      textColor: textColor,
                      subTextColor: mutedTextColor,
                      iconColor: iconColor,
                      isDark: isDark,
                    );
                  },
                ),
                const SizedBox(height: 24),
                _buildHeader('Library & updates', subTextColor),
                ListTile(
                  title: const Text('Listening stats & ListenBrainz'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ListeningScreen()),
                  ),
                ),
                ListTile(
                  title: const Text('Back up library'),
                  onTap: () => _run(() => LibraryBackup.transfer()),
                ),
                ListTile(
                  title: const Text('Export playlist'),
                  onTap: () async {
                    final names = settings.playlistsNotifier.value.keys;
                    final name = await showModalBottomSheet<String>(
                      context: context,
                      builder: (context) => ListView(
                        children: [
                          if (names.isEmpty)
                            const ListTile(
                              title: Text('Create a playlist first'),
                            ),
                          for (final name in names)
                            ListTile(
                              title: Text(name),
                              onTap: () => Navigator.pop(context, name),
                            ),
                        ],
                      ),
                    );
                    if (name != null) {
                      await _run(() => LibraryBackup.transfer(playlist: name));
                    }
                  },
                ),
                ListTile(
                  title: const Text('Import playlist or restore backup'),
                  subtitle: const Text(
                    'Merge library and apply saved settings',
                  ),
                  onTap: () =>
                      _run(() => LibraryBackup.transfer(restoreFile: true)),
                ),
                ListTile(
                  title: const Text('Relink local track'),
                  onTap: () => _run(_relink),
                ),
                ListTile(
                  title: const Text('Check for updates'),
                  onTap: () => _run(_updates),
                ),
                _buildHeader('General Info', subTextColor),
                const SizedBox(height: 12),
                FutureBuilder<PackageInfo>(
                  future: _info,
                  builder: (_, info) => _buildInfoCard(
                    title: 'Vinandi',
                    version: info.hasData ? 'v${info.data!.version}' : '',
                    description: 'Streaming and offline music, together in one library.',
                    icon: Icons.info_outline_rounded,
                    textColor: textColor,
                    subTextColor: mutedTextColor,
                    descriptionColor: subTextColor,
                    iconColor: iconColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(String title, Color color) {
    return Text(
      title,
      style: TextStyle(
        color: color,
        fontSize: 14,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.8,
      ),
    );
  }

  Widget _buildSwitchSetting({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required IconData icon,
    required Color textColor,
    required Color subTextColor,
    required Color iconColor,
    required bool isDark,
  }) {
    return GlassContainer(
      opacity: isDark ? 0.08 : 0.05,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      borderRadius: BorderRadius.circular(20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: textColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(color: subTextColor, fontSize: 12),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            activeThumbColor: VinandiTheme.gold,
            activeTrackColor: VinandiTheme.gold.withValues(alpha: 0.3),
            inactiveThumbColor: isDark ? Colors.white30 : Colors.black38,
            inactiveTrackColor: isDark ? Colors.white12 : Colors.black12,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildClickableSetting({
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required IconData icon,
    required Color textColor,
    required Color subTextColor,
    required Color iconColor,
    required bool isDark,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: GlassContainer(
        opacity: isDark ? 0.08 : 0.05,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        borderRadius: BorderRadius.circular(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: textColor.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(color: subTextColor, fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, color: iconColor, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownSetting({
    required String title,
    required String subtitle,
    required String value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
    required IconData icon,
    required Color textColor,
    required Color subTextColor,
    required Color iconColor,
    required bool isDark,
  }) {
    return GlassContainer(
      opacity: isDark ? 0.08 : 0.05,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      borderRadius: BorderRadius.circular(20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: textColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(color: subTextColor, fontSize: 12),
                ),
              ],
            ),
          ),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              dropdownColor: isDark ? const Color(0xFF1E262C) : Colors.white,
              icon: Icon(Icons.arrow_drop_down, color: textColor),
              style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                color: textColor,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
              items: options.map((String option) {
                return DropdownMenuItem<String>(
                  value: option,
                  child: Text(option),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliderSetting({
    required String title,
    required String subtitle,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
    required IconData icon,
    required Color textColor,
    required Color subTextColor,
    required Color iconColor,
  }) {
    return GlassContainer(
      opacity: Theme.of(context).brightness == Brightness.dark ? 0.08 : 0.05,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      borderRadius: BorderRadius.circular(20),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: textColor.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(color: subTextColor, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3.0,
              activeTrackColor: VinandiTheme.gold,
              inactiveTrackColor: VinandiTheme.gold.withValues(alpha: 0.15),
              thumbColor: VinandiTheme.gold,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
              overlayColor: VinandiTheme.gold.withValues(alpha: 0.1),
            ),
            child: Slider(
              min: min,
              max: max,
              value: value,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required String title,
    required String version,
    required String description,
    required IconData icon,
    required Color textColor,
    required Color subTextColor,
    required Color descriptionColor,
    required Color iconColor,
  }) {
    return GlassContainer(
      opacity: Theme.of(context).brightness == Brightness.dark ? 0.08 : 0.05,
      padding: const EdgeInsets.all(16),
      borderRadius: BorderRadius.circular(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: textColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      version,
                      style: TextStyle(color: subTextColor, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: TextStyle(
                    color: descriptionColor,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

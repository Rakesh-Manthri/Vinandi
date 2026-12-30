import 'dart:io';
import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import '../../core/widgets/glass_container.dart';
import '../../core/widgets/mesh_background.dart';
import '../../core/theme/app_theme.dart';
import '../../core/di/service_locator.dart';
import '../../core/services/playlist_service.dart';
import '../../core/services/audio_handler.dart';

class EqualizerScreen extends StatefulWidget {
  const EqualizerScreen({super.key});

  @override
  State<EqualizerScreen> createState() => _EqualizerScreenState();
}

class _EqualizerScreenState extends State<EqualizerScreen> {
  final bool _isAndroid = Platform.isAndroid;
  bool _eqEnabled = false;
  bool _loudnessEnabled = false;
  double _loudnessGain = 0.0;
  bool _loadingParams = true;
  Map<String, dynamic>? _eqParams;
  String _selectedPreset = 'Regular';

  @override
  void initState() {
    super.initState();
    _loadInitialState();
    getIt<PlaylistService>().equalizerPresetNotifier.addListener(_onPresetChangedExternally);
  }

  @override
  void dispose() {
    getIt<PlaylistService>().equalizerPresetNotifier.removeListener(_onPresetChangedExternally);
    super.dispose();
  }

  void _onPresetChangedExternally() {
    if (mounted) {
      setState(() {
        _selectedPreset = getIt<PlaylistService>().equalizerPresetNotifier.value;
      });
    }
  }

  Future<void> _loadInitialState() async {
    final playlistService = getIt<PlaylistService>();
    _eqEnabled = playlistService.equalizerEnabledNotifier.value;
    _loudnessEnabled = playlistService.loudnessEnabledNotifier.value;
    _loudnessGain = playlistService.loudnessGainNotifier.value;
    _selectedPreset = playlistService.equalizerPresetNotifier.value;

    if (_isAndroid) {
      try {
        final audioHandler = getIt<AudioHandler>() as MyAudioHandler;
        _eqParams = await audioHandler.getEqualizerParameters();
      } catch (e) {
        debugPrint('⚠️ Error loading equalizer parameters: $e');
      }
    }

    if (mounted) {
      setState(() {
        _loadingParams = false;
      });
    }
  }

  Future<void> _toggleLoudness(bool enabled) async {
    setState(() {
      _loudnessEnabled = enabled;
    });
    final audioHandler = getIt<AudioHandler>() as MyAudioHandler;
    await audioHandler.setLoudnessEnabled(enabled);
  }

  Future<void> _setLoudnessGain(double gain) async {
    setState(() {
      _loudnessGain = gain;
    });
    final audioHandler = getIt<AudioHandler>() as MyAudioHandler;
    await audioHandler.setLoudnessGain(gain);
  }

  Future<void> _toggleEqualizer(bool enabled) async {
    setState(() {
      _eqEnabled = enabled;
    });
    final audioHandler = getIt<AudioHandler>() as MyAudioHandler;
    await audioHandler.setEqualizerEnabled(enabled);
  }

  Future<void> _selectPreset(String presetName) async {
    setState(() {
      _selectedPreset = presetName;
    });
    final audioHandler = getIt<AudioHandler>() as MyAudioHandler;
    await audioHandler.setEqualizerPreset(presetName);

    final params = await audioHandler.getEqualizerParameters();
    if (mounted && params != null) {
      setState(() {
        _eqParams = params;
      });
    }
  }

  void _onBandGainChanged(int index, double gain) {
    setState(() {
      if (_eqParams != null && _eqParams!['bands'] != null) {
        final bands = _eqParams!['bands'] as List;
        final band = bands.firstWhere((b) => b['index'] == index);
        band['gain'] = gain;
      }
    });

    final audioHandler = getIt<AudioHandler>() as MyAudioHandler;
    audioHandler.setEqualizerBandGain(index, gain);
  }

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).colorScheme.onSurface;
    final subTextColor = textColor.withValues(alpha: 0.6);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: MeshBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Custom Glassmorphic Navigation Bar
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24.0,
                  vertical: 16.0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: GlassContainer(
                        blur: 15,
                        opacity: 0.2,
                        padding: const EdgeInsets.all(12),
                        borderRadius: BorderRadius.circular(20),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: textColor,
                          size: 20,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Equalizer & Loudness',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 44), // Spacer for centering
                  ],
                ),
              ),

              // Content area
              Expanded(
                child: _buildBody(context, textColor, subTextColor, isDark),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, Color textColor, Color subTextColor, bool isDark) {
    if (!_isAndroid) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: GlassContainer(
            blur: 20,
            opacity: isDark ? 0.08 : 0.05,
            padding: const EdgeInsets.all(28),
            borderRadius: BorderRadius.circular(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: VinandiTheme.gold.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.android_rounded,
                    color: VinandiTheme.gold,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Android Exclusive Feature',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'The hardware Equalizer and Loudness Enhancer are platform-specific features built into Android.\n\nOn this device, Vinandi plays audio utilizing high-fidelity defaults.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: subTextColor,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_loadingParams) {
      return const Center(
        child: CircularProgressIndicator(
          color: VinandiTheme.gold,
        ),
      );
    }

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      children: [
        // LOUDNESS ENHANCER SECTION
        _buildSectionHeader('Loudness Enhancer', subTextColor),
        const SizedBox(height: 12),
        GlassContainer(
          blur: 15,
          opacity: isDark ? 0.08 : 0.05,
          padding: const EdgeInsets.all(20),
          borderRadius: BorderRadius.circular(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.volume_up_rounded, color: textColor),
                      const SizedBox(width: 12),
                      Text(
                        'Boost Loudness',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Switch.adaptive(
                    value: _loudnessEnabled,
                    activeThumbColor: VinandiTheme.gold,
                    activeTrackColor: VinandiTheme.gold.withValues(alpha: 0.3),
                    inactiveThumbColor: isDark ? Colors.white30 : Colors.black38,
                    inactiveTrackColor: isDark ? Colors.white12 : Colors.black12,
                    onChanged: _toggleLoudness,
                  ),
                ],
              ),
              if (_loudnessEnabled) ...[
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Target Gain',
                      style: TextStyle(color: subTextColor, fontSize: 14),
                    ),
                    Text(
                      '${(_loudnessGain * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(
                        color: VinandiTheme.gold,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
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
                    min: -1.0,
                    max: 1.0,
                    value: _loudnessGain,
                    onChanged: _setLoudnessGain,
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 32),

        // EQUALIZER SECTION
        _buildSectionHeader('Equalizer Bands', subTextColor),
        const SizedBox(height: 12),
        GlassContainer(
          blur: 15,
          opacity: isDark ? 0.08 : 0.05,
          padding: const EdgeInsets.all(20),
          borderRadius: BorderRadius.circular(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.equalizer_rounded, color: textColor),
                      const SizedBox(width: 12),
                      Text(
                        'Equalizer Support',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Switch.adaptive(
                    value: _eqEnabled,
                    activeThumbColor: VinandiTheme.gold,
                    activeTrackColor: VinandiTheme.gold.withValues(alpha: 0.3),
                    inactiveThumbColor: isDark ? Colors.white30 : Colors.black38,
                    inactiveTrackColor: isDark ? Colors.white12 : Colors.black12,
                    onChanged: _toggleEqualizer,
                  ),
                ],
              ),
              if (_eqEnabled && _eqParams == null && !_loadingParams)
                TextButton(onPressed:_loadInitialState,child:const Text('Start playback and tap to load audio bands')),
              if (_eqEnabled && _eqParams != null) ...[
                const SizedBox(height: 20),
                _buildPresetButton(context, textColor, subTextColor, isDark),
                const SizedBox(height: 24),
                _buildEqualizerSliders(context, textColor, subTextColor),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, Color color) {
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

  Widget _buildPresetButton(BuildContext context, Color textColor, Color subTextColor, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Preset Mode',
          style: TextStyle(
            color: textColor,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        GestureDetector(
          onTap: () => _showPresetsBottomSheet(context, textColor, subTextColor, isDark),
          child: GlassContainer(
            blur: 10,
            opacity: isDark ? 0.08 : 0.12,
            borderWidth: 1.0,
            borderColor: VinandiTheme.gold.withValues(alpha: 0.3),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            borderRadius: BorderRadius.circular(16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _selectedPreset,
                  style: const TextStyle(
                    color: VinandiTheme.gold,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: VinandiTheme.gold.withValues(alpha: 0.7),
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showPresetsBottomSheet(BuildContext context, Color textColor, Color subTextColor, bool isDark) {
    final presetsList = [
      'Custom',
      'Regular',
      'Classical',
      'Dance',
      'Flat',
      'Folk',
      'Heavy Metal',
      'Hip-Hop',
      'Jazz',
      'Pop',
      'Rock',
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.4),
      builder: (context) {
        return GlassContainer(
          blur: 25,
          opacity: isDark ? 0.15 : 0.6,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(32),
            topRight: Radius.circular(32),
          ),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: textColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Select Equalizer Preset',
                style: TextStyle(
                  color: textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 20),
              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: presetsList.map((preset) {
                      final isSelected = _selectedPreset == preset;
                      return InkWell(
                        onTap: () {
                          Navigator.pop(context);
                          _selectPreset(preset);
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: GlassContainer(
                          blur: 5,
                          opacity: isSelected 
                              ? (isDark ? 0.20 : 0.35) 
                              : (isDark ? 0.04 : 0.08),
                          borderWidth: 1.0,
                          borderColor: isSelected 
                              ? VinandiTheme.gold 
                              : textColor.withValues(alpha: 0.1),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          borderRadius: BorderRadius.circular(16),
                          child: Text(
                            preset,
                            style: TextStyle(
                              color: isSelected ? VinandiTheme.gold : textColor,
                              fontSize: 14,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEqualizerSliders(BuildContext context, Color textColor, Color subTextColor) {
    final bands = (_eqParams?['bands'] as List?) ?? [];
    final minDb = (_eqParams?['minDecibels'] as num?)?.toDouble() ?? -15.0;
    final maxDb = (_eqParams?['maxDecibels'] as num?)?.toDouble() ?? 15.0;

    if (bands.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'No frequency bands available',
            style: TextStyle(color: subTextColor, fontStyle: FontStyle.italic),
          ),
        ),
      );
    }

    return SizedBox(
      height: 280,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: bands.map((bandMap) {
          final band = Map<String, dynamic>.from(bandMap);
          final double gain = (band['gain'] as num?)?.toDouble() ?? 0.0;
          final double centerFreq = (band['centerFrequency'] as num?)?.toDouble() ?? 1000.0;
          final int index = band['index'] as int;

          // Format frequency label nicely (e.g. 1.5 kHz instead of 1500 Hz)
          String freqLabel;
          if (centerFreq >= 1000) {
            freqLabel = '${(centerFreq / 1000).toStringAsFixed(centerFreq % 1000 == 0 ? 0 : 1)} kHz';
          } else {
            freqLabel = '${centerFreq.toStringAsFixed(0)} Hz';
          }

          return Expanded(
            child: Column(
              children: [
                Text(
                  '${gain > 0 ? '+' : ''}${gain.toStringAsFixed(1)}',
                  style: TextStyle(
                    color: VinandiTheme.gold,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3.0,
                      activeTrackColor: VinandiTheme.gold,
                      inactiveTrackColor: VinandiTheme.gold.withValues(alpha: 0.15),
                      thumbColor: VinandiTheme.gold,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
                      overlayColor: VinandiTheme.gold.withValues(alpha: 0.1),
                    ),
                    child: RotatedBox(
                      quarterTurns: 3,
                      child: Slider(
                        min: minDb,
                        max: maxDb,
                        value: gain.clamp(minDb, maxDb),
                        onChanged: (val) => _onBandGainChanged(index, val),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  freqLabel,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

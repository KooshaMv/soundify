import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:soundify/core/theme.dart';
import 'package:soundify/features/music/music_controller.dart';
import 'package:just_audio/just_audio.dart';

/// پلیر تمام‌صفحه: کاور بزرگ، اکولایزر متحرک، نوار پیشرفت و کنترل‌ها.
class FullPlayerScreen extends StatefulWidget {
  const FullPlayerScreen({super.key});

  @override
  State<FullPlayerScreen> createState() => _FullPlayerScreenState();
}

class _FullPlayerScreenState extends State<FullPlayerScreen> {
  @override
  Widget build(BuildContext context) {
    final music = context.watch<MusicController>();
    final t = music.current;
    if (t == null) return const SizedBox.shrink();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF221A19), Color(0xFF121212)],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'بستن پلیر',
                        icon: const Icon(Icons.keyboard_arrow_down_rounded,
                            color: AppColors.darkText, size: 30),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const Expanded(
                          child: Text('در حال پخش',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: AppColors.darkText, fontSize: 16))),
                      // Shuffle
                      IconButton(
                        icon: Icon(
                            music.shuffle
                                ? Icons.shuffle_rounded
                                : Icons.shuffle_outlined,
                            color: music.shuffle
                                ? AppColors.accent
                                : AppColors.darkMuted,
                            size: 24),
                        onPressed: music.toggleShuffle,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Hero(
                    tag: 'cover-${t.id}',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          AspectRatio(
                            aspectRatio: 1,
                            child: CachedNetworkImage(
                              imageUrl: t.coverUrl,
                              fit: BoxFit.cover,
                              errorWidget: (_, _, _) => Container(
                                color: AppColors.darkSurfaceHigh,
                                child: const Icon(Icons.music_note_rounded,
                                    color: AppColors.darkMuted, size: 60),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  // اکولایزر (نمایش متحرک هماهنگ با پخش)
                  Center(
                    child: SizedBox(
                      width: 120,
                      height: 30,
                      child: IgnorePointer(
                        child: _Equalizer(
                            playing: music.isPlaying,
                            color: AppColors.accent),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(t.title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.darkText,
                          fontSize: 22,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text('${t.artist}${t.album.isEmpty ? '' : ' • ${t.album}'}',
                      style: const TextStyle(
                          color: AppColors.darkMuted, fontSize: 15)),
                  const SizedBox(height: 26),
                  _ProgressBar(music: music),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        tooltip: 'آهنگ قبلی',
                        icon: const Icon(Icons.skip_previous_rounded,
                            color: AppColors.darkText, size: 34),
                        onPressed: music.previous,
                      ),
                      _PlayButton(music: music),
                      IconButton(
                        tooltip: 'آهنگ بعدی',
                        icon: const Icon(Icons.skip_next_rounded,
                            color: AppColors.darkText, size: 34),
                        onPressed: music.next,
                      ),
                      IconButton(
                        icon: Icon(
                            _loopIcon(music.loopMode),
                            color: music.loopMode != LoopMode.off
                                ? AppColors.accent
                                : AppColors.darkMuted,
                            size: 26),
                        onPressed: music.cycleLoop,
                      ),
                    ],
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  IconData _loopIcon(LoopMode m) => switch (m) {
        LoopMode.off => Icons.repeat_rounded,
        LoopMode.one => Icons.repeat_one_rounded,
        LoopMode.all => Icons.repeat_rounded,
      };
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.music});

  final MusicController music;

  @override
  Widget build(BuildContext context) {
    final playing = music.isPlaying;
    return Container(
      width: 84,
      height: 84,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.accent,
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withValues(alpha: 0.35),
            blurRadius: 28,
            spreadRadius: 2,
          ),
        ],
      ),
      child: IconButton(
        iconSize: 44,
        tooltip: playing ? 'توقف' : 'پخش',
                        icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            color: Colors.white),
        onPressed: music.toggle,
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.music});

  final MusicController music;

  @override
  Widget build(BuildContext context) {
    final total = music.duration;
    final pos = music.position;
    final totalMs =
        total.inMilliseconds <= 0 ? 1 : total.inMilliseconds.toDouble();
    final value = (pos.inMilliseconds / totalMs).clamp(0.0, 1.0);

    return Column(
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            thumbColor: AppColors.accent,
            activeTrackColor: AppColors.accent,
            inactiveTrackColor: AppColors.darkMuted.withValues(alpha: 0.3),
            overlayColor: AppColors.accent.withValues(alpha: 0.08),
          ),
          child: Slider(
            value: value,
            onChanged: (v) => music.seekByFraction(v),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(_fmt(pos)),
            Text(_fmt(total)),
          ],
        ),
      ],
    );
  }

  String _fmt(Duration d) {
    final m = d.inSeconds ~/ 60;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}

/// A lightweight animated equalizer; the bars dance while playing.
class _Equalizer extends StatefulWidget {
  const _Equalizer({required this.playing, required this.color});

  final bool playing;
  final Color color;

  @override
  State<_Equalizer> createState() => _EqualizerState();
}

class _EqualizerState extends State<_Equalizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      lowerBound: 0,
      upperBound: 1,
    )
      ..repeat(period: const Duration(milliseconds: 900));

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        return CustomPaint(
          painter: _EqualizerPainter(
              progress: _anim.value, color: widget.color,
              playing: widget.playing),
          size: const Size(210, 80),
        );
      },
    );
  }
}

class _EqualizerPainter extends CustomPainter {
  _EqualizerPainter({
    required this.progress,
    required this.color,
    required this.playing,
  });

  final double progress;
  final Color color;
  final bool playing;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    const bars = 9;
    final w = size.width / (bars * 2 - 1);
    final heights = List<double>.generate(bars, (i) {
      // A different pseudo-random height per bar that evolves over time.
      final phase = progress * 2 * math.pi;
      final f = (i + 1) / bars;
      final h = 0.18 + 0.82 * (math.sin(phase + f * 9 + i * 1.7)).abs();
      return h * size.height;
    });
    for (var i = 0; i < bars; i++) {
      final h = playing ? heights[i] : size.height * 0.12;
      final x = i * 2 * w + w / 2;
      final rect = Rect.fromCenter(
          center: Offset(x, size.height - h / 2),
          width: w,
          height: h);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(3)), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _EqualizerPainter old) =>
      old.playing != playing || old.progress != progress;
}


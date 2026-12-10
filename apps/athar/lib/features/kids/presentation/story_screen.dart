import 'dart:async';

import 'package:athar_content/athar_content.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../shared/async_view.dart';
import '../../../shared/place_image.dart';
import 'kids_scope.dart';

/// K-Story (kids, dark): scene art (no humans), the scene text at the child's level with current-word highlight,
/// prev / pause / next, one dot per scene. Until AUD-01 the highlight follows a reading-pace timer (no synthetic voice).
class StoryScreen extends ConsumerStatefulWidget {
  const StoryScreen({super.key, required this.sceneIndex});
  final int sceneIndex;
  @override
  ConsumerState<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends ConsumerState<StoryScreen> {
  late int _index = widget.sceneIndex;
  int _word = -1;
  bool _playing = true;
  Timer? _timer;
  final _started = DateTime.now().toUtc().millisecondsSinceEpoch;
  String? _profileId;
  SessionsRepository? _sessions; // captured in build: ref must not be used in dispose

  static const _msPerWord = 520;

  @override
  void dispose() {
    _timer?.cancel();
    final id = _profileId, sessions = _sessions;
    if (id != null && sessions != null) {
      final now = DateTime.now().toUtc().millisecondsSinceEpoch;
      unawaited(sessions.add(id, 'story:$_index', startedAt: _started, durationMs: now - _started));
    }
    super.dispose();
  }

  void _start(List<String> words, Scene scene) {
    _timer?.cancel();
    if (!_playing) return;
    final speed = ref.read(readingSpeedProvider);
    _timer = Timer.periodic(Duration(milliseconds: (_msPerWord / speed).round()), (t) {
      if (!mounted) return;
      if (_word >= words.length - 1) {
        t.cancel();
        setState(() => _playing = false);
        _complete(scene);
        return;
      }
      setState(() => _word++);
    });
  }

  Future<void> _complete(Scene scene) async {
    final p = ref.read(activeProfileProvider).valueOrNull;
    if (p == null) return;
    await ref.read(userDataProvider).progress.record(p.id, scene.id, ProgressKind.scene, completed: true, stars: 3);
  }

  void _go(int i, int total) {
    if (i >= total) {
      // the story ends with its moral and quiz when it has one, else straight to the reward
      final event = ref.read(kidsEventProvider).valueOrNull;
      final hasQuiz = event != null && (ref.read(quizProvider(event.id)).valueOrNull?.isNotEmpty ?? false);
      context.go(hasQuiz ? '/kids/quiz' : '/kids/reward?stars=3');
      return;
    }
    _timer?.cancel();
    _timer = null;
    setState(() {
      _index = i.clamp(0, total - 1);
      _word = -1;
      _playing = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    _profileId ??= ref.watch(activeProfileProvider).valueOrNull?.id;
    _sessions ??= ref.read(userDataProvider).sessions;
    final level = ref.watch(kidsLevelProvider);
    final base = Theme.of(context);
    final kidsLevel = level == ReadingLevel.young ? KidsLevel.young : (level == ReadingLevel.teen ? KidsLevel.teen : KidsLevel.kids);
    return Theme(
      data: AppTheme.kids(Brightness.dark, level: kidsLevel).copyWith(textTheme: base.textTheme.apply(bodyColor: KidsColors.dark.textPrimary)),
      child: Builder(builder: (context) {
        final c = Theme.of(context).extension<KidsColors>()!;
        final t = Theme.of(context).textTheme;
        return Scaffold(
          backgroundColor: c.bgCanvas,
          body: AsyncView(ref.watch(kidsEventProvider), data: (event) {
            if (event == null) return const NoContentNotice();
            return AsyncView(ref.watch(scenesProvider(event.id)), data: (scenes) {
              if (scenes.isEmpty) return const NoContentNotice();
              final i = _index.clamp(0, scenes.length - 1);
              final scene = scenes[i];
              final text = scene.texts[level] ?? scene.texts[ReadingLevel.kids] ?? '';
              final words = text.split(' ').where((w) => w.isNotEmpty).toList();
              if (_timer == null || !_timer!.isActive) {
                if (_playing && _word < words.length - 1) WidgetsBinding.instance.addPostFrameCallback((_) => _start(words, scene));
              }
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                  flex: 5,
                  child: Stack(children: [
                    Positioned.fill(child: PlaceImage(asset: scene.imageAsset, label: scene.title)),
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: KidsBar(title: 'المشهد ${i + 1} من ${scenes.length}', dark: true, onClose: () => context.go('/kids')),
                    ),
                  ]),
                ),
                Expanded(
                  flex: 4,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(Space.s24),
                    child: Column(children: [
                      Semantics(
                        label: text,
                        excludeSemantics: true,
                        child: Wrap(spacing: Space.s8, runSpacing: Space.s8, children: [
                          for (var w = 0; w < words.length; w++)
                            GestureDetector(
                              onTap: () => setState(() {
                                _word = w - 1; // replay from this word
                                _playing = true;
                                _timer?.cancel();
                                _timer = null;
                              }),
                              child: AnimatedContainer(
                                duration: Motion.of(context, Motion.kidsShort ~/ 2),
                                padding: const EdgeInsets.symmetric(horizontal: Space.s4),
                                decoration: BoxDecoration(
                                  color: w == _word ? c.surfaceSand : null,
                                  borderRadius: BorderRadius.circular(Space.s8),
                                ),
                                child: Text(words[w],
                                    style: t.headlineSmall?.copyWith(
                                      color: w == _word ? c.textOnSand : (w < _word ? c.textOnNight : c.textSecondary),
                                    )),
                              ),
                            ),
                        ]),
                      ),
                      const SizedBox(height: Space.s24),
                      Row(children: [
                        _Round(icon: Icons.chevron_right_rounded, label: 'السابق', onTap: i == 0 ? null : () => _go(i - 1, scenes.length)),
                        const SizedBox(width: Space.s16),
                        Expanded(
                          child: KidsButton(
                            label: _playing ? 'إيقاف مؤقت' : (_word >= words.length - 1 ? 'أعد' : 'تابع'),
                            icon: _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            onPressed: () => setState(() {
                              if (!_playing && _word >= words.length - 1) _word = -1;
                              _playing = !_playing;
                              _timer?.cancel();
                              _timer = null;
                            }),
                          ),
                        ),
                        const SizedBox(width: Space.s16),
                        _Round(icon: Icons.chevron_left_rounded, label: 'التالي', onTap: () => _go(i + 1, scenes.length)),
                      ]),
                      const SizedBox(height: Space.s16),
                      Semantics(
                        label: 'المشهد ${i + 1} من ${scenes.length}',
                        excludeSemantics: true,
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          for (var d = 0; d < scenes.length; d++)
                            Container(
                              margin: const EdgeInsets.symmetric(horizontal: Space.s4),
                              width: d == i ? Space.s24 + Space.s8 : Space.s12,
                              height: Space.s12,
                              decoration: BoxDecoration(
                                color: d == i ? c.surfaceSand : (ref.watch(completedScenesProvider).contains(scenes[d].id) ? c.surfacePalm : c.surfaceRaised),
                                borderRadius: BorderRadius.circular(Radii.pill),
                              ),
                            ),
                        ]),
                      ),
                      const SizedBox(height: Space.s12),
                      Text('المس أي كلمة لتبدأ منها', style: t.bodySmall?.copyWith(color: c.textSecondary)),
                    ]),
                  ),
                ),
              ]);
            });
          }),
        );
      }),
    );
  }
}

class _Round extends StatelessWidget {
  const _Round({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<KidsColors>()!;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        child: Container(
          width: Sizes.touchYoung,
          height: Sizes.touchYoung,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: onTap == null ? c.surfaceRaised : c.textSecondary, width: 2.5)),
          child: Icon(icon, color: onTap == null ? c.surfaceRaised : c.textOnNight, size: Sizes.iconGrid * 1.4),
        ),
      ),
    );
  }
}

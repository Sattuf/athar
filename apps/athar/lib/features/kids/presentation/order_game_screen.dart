import 'dart:math';

import 'package:athar_content/athar_content.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../shared/async_view.dart';
import '../../../shared/scene_art.dart';
import 'kids_scope.dart';

/// Pure game rules (unit-tested): which slots hold the wrong scene.
List<int> wrongSlots(List<int?> slots, List<int> answer) => [
      for (var i = 0; i < answer.length; i++)
        if (slots[i] != answer[i]) i,
    ];

/// Stars from attempts: first try 3, second 2, then 1.
int starsForAttempts(int attempts) => attempts <= 1 ? 3 : (attempts == 2 ? 2 : 1);

/// K-Order: put 4 picture cards into slots 1–4 (drag, or tap a card then a slot). Wrong = gentle «حاول مرة أخرى».
class OrderGameScreen extends ConsumerStatefulWidget {
  const OrderGameScreen({super.key, this.seed});
  final int? seed;
  @override
  ConsumerState<OrderGameScreen> createState() => _OrderGameScreenState();
}

class _OrderGameScreenState extends ConsumerState<OrderGameScreen> {
  List<int>? _answer; // scene indexes in story order
  List<int> _deck = []; // shuffled cards not placed yet
  List<int?> _slots = List.filled(4, null);
  int? _picked;
  int _attempts = 0;
  bool _tryAgain = false;

  void _setup(int sceneCount) {
    final rnd = Random(widget.seed);
    final picks = (List<int>.generate(sceneCount, (i) => i)..shuffle(rnd)).take(4).toList()..sort();
    _answer = picks;
    _deck = [...picks]..shuffle(rnd);
    if (_deck.join() == picks.join()) _deck = _deck.reversed.toList();
  }

  void _place(int card, int slot) => setState(() {
        _tryAgain = false;
        final prev = _slots[slot];
        _slots = [..._slots]..[slot] = card;
        _deck = [..._deck]..remove(card);
        if (prev != null) _deck = [..._deck, prev];
        _picked = null;
      });

  Future<void> _check(String eventId, List<Scene> scenes) async {
    _attempts++;
    final wrong = wrongSlots(_slots, _answer!);
    if (wrong.isEmpty) {
      final stars = starsForAttempts(_attempts);
      final p = ref.read(activeProfileProvider).valueOrNull;
      if (p != null) {
        final user = ref.read(userDataProvider);
        await user.progress.record(p.id, '$eventId.game.order', ProgressKind.game, completed: true, stars: stars);
        final now = DateTime.now().toUtc().millisecondsSinceEpoch;
        await user.sessions.add(p.id, 'game:order', startedAt: now, durationMs: 0);
      }
      if (mounted) context.go('/kids/reward?stars=$stars');
      return;
    }
    setState(() {
      _tryAgain = true;
      for (final i in wrong) {
        final card = _slots[i];
        if (card != null) _deck = [..._deck, card];
        _slots = [..._slots]..[i] = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<KidsColors>()!;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: KidsBar(title: 'رتّب الأحداث', onClose: () => context.go('/kids')),
      body: AsyncView(ref.watch(kidsEventProvider), data: (event) {
        if (event == null) return const NoContentNotice();
        return AsyncView(ref.watch(scenesProvider(event.id)), data: (scenes) {
          if (scenes.length < 4) return const CalmNotice(title: 'اللعبة تحتاج أربعة مشاهد معتمدة', icon: Icons.hourglass_empty);
          if (_answer == null) _setup(scenes.length);
          final full = _slots.every((s) => s != null);
          return ListView(padding: const EdgeInsets.all(Space.s16), children: [
            Text('اسحب كل صورة إلى مكانها: ماذا حدث أولًا؟', style: t.titleMedium),
            const SizedBox(height: Space.s16),
            Row(children: [
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(width: Space.s8),
                Expanded(
                  child: DragTarget<int>(
                    onAcceptWithDetails: (d) => _place(d.data, i),
                    builder: (context, cand, _) => Semantics(
                      button: true,
                      label: 'المكان ${i + 1}${_slots[i] == null ? '، فارغ' : '، ${scenes[_slots[i]!].title}'}',
                      excludeSemantics: true,
                      child: GestureDetector(
                        onTap: _picked == null ? null : () => _place(_picked!, i),
                        child: AspectRatio(
                          aspectRatio: .75,
                          child: Container(
                            decoration: BoxDecoration(
                              color: cand.isNotEmpty || _picked != null ? c.surfaceSky.withValues(alpha: .35) : c.surfaceDisabled,
                              borderRadius: BorderRadius.circular(Radii.kidsMd),
                              border: Border.all(color: c.textSecondary, width: 2),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: _slots[i] == null
                                ? Center(child: Text('${i + 1}', style: t.headlineSmall?.copyWith(color: c.textSecondary)))
                                : _Card(scene: scenes[_slots[i]!], index: _slots[i]!),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ]),
            const SizedBox(height: Space.s16),
            AnimatedOpacity(
              opacity: _tryAgain ? 1 : 0,
              duration: Motion.of(context, Motion.kidsShort),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.refresh_rounded, color: c.textSand),
                const SizedBox(width: Space.s8),
                Text('حاول مرة أخرى', style: t.titleMedium?.copyWith(color: c.textSand)),
              ]),
            ),
            const SizedBox(height: Space.s16),
            Wrap(alignment: WrapAlignment.center, spacing: Space.s12, runSpacing: Space.s12, children: [
              for (final card in _deck)
                Draggable<int>(
                  data: card,
                  feedback: SizedBox(width: Space.s64 * 1.5, height: Space.s64 * 2, child: Material(color: Colors.transparent, child: _Card(scene: scenes[card], index: card))),
                  childWhenDragging: SizedBox(width: Space.s64 * 1.5, height: Space.s64 * 2),
                  child: Semantics(
                    button: true,
                    selected: _picked == card,
                    label: scenes[card].title,
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: () => setState(() => _picked = _picked == card ? null : card),
                      child: Container(
                        width: Space.s64 * 1.5,
                        height: Space.s64 * 2,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(Radii.kidsMd),
                          border: Border.all(color: _picked == card ? c.focusRing : Colors.transparent, width: 4),
                        ),
                        child: _Card(scene: scenes[card], index: card),
                      ),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: Space.s24),
            KidsButton(label: 'تحقّق', icon: Icons.check_rounded, tone: KidsTone.palm, onPressed: full ? () => _check(event.id, scenes) : null),
          ]);
        });
      }),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.scene, required this.index});
  final Scene scene;
  final int index;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<KidsColors>()!;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.kidsMd - 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: SceneArt(art: scene.art, scene: index, label: scene.title)),
        Container(
          color: c.bgSurface,
          padding: const EdgeInsets.all(Space.s4),
          child: Text(scene.title, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c.textOnSurface, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}

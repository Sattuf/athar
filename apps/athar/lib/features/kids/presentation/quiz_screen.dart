import 'dart:async';

import 'package:athar_content/athar_content.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../shared/async_view.dart';
import 'kids_scope.dart';

/// Stars for a quiz: one for finishing, plus one for each question answered right on the first try, up to three.
int quizStars(int firstTry, int total) => total == 0 ? 3 : (1 + (firstTry * 2 / total).round()).clamp(1, 3);

/// The end of a kids' story: its moral, then a short quiz. A wrong choice is never shown in red — the child simply
/// tries again (calm feedback, AGENTS.md). Offline: everything comes from the installed pack.
class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key});
  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  int _q = 0;
  int _firstTry = 0;
  bool _missed = false;
  final Set<int> _tried = {};

  Future<void> _choose(String eventId, List<QuizQuestion> qs, int choice) async {
    final q = qs[_q];
    if (choice != q.answer) {
      setState(() {
        _missed = true;
        _tried.add(choice);
      });
      unawaited(SemanticsService.sendAnnouncement(View.of(context), 'حاول مرة أخرى', TextDirection.rtl));
      return;
    }
    if (!_missed) _firstTry++;
    if (_q + 1 < qs.length) {
      setState(() {
        _q++;
        _missed = false;
        _tried.clear();
      });
      unawaited(SemanticsService.sendAnnouncement(View.of(context), 'أحسنت!', TextDirection.rtl));
      return;
    }
    final stars = quizStars(_firstTry, qs.length);
    final p = ref.read(activeProfileProvider).valueOrNull;
    if (p != null) await ref.read(userDataProvider).progress.record(p.id, '$eventId.quiz', ProgressKind.game, completed: true, stars: stars);
    if (mounted) context.go('/kids/reward?stars=$stars');
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<KidsColors>()!;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: KidsBar(title: 'اختبر نفسك', onClose: () => context.go('/kids')),
      body: SafeArea(
        child: AsyncView(ref.watch(kidsEventProvider), data: (event) {
          if (event == null) return const NoContentNotice();
          final moral = ref.watch(lessonsProvider((event.id, 'kids'))).valueOrNull?.firstOrNull;
          return AsyncView(ref.watch(quizProvider(event.id)), data: (qs) {
            if (qs.isEmpty) return const CalmNotice(title: 'الأسئلة قيد المراجعة', body: 'تظهر بعد أن يعتمدها المراجع.', icon: Icons.hourglass_empty);
            final q = qs[_q.clamp(0, qs.length - 1)];
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(padding: const EdgeInsets.all(Space.s16), children: [
                  if (moral != null && _q == 0)
                    Container(
                      padding: const EdgeInsets.all(Space.s16),
                      margin: const EdgeInsets.only(bottom: Space.s16),
                      decoration: BoxDecoration(color: c.surfaceSand, borderRadius: BorderRadius.circular(Radii.kidsMd)),
                      child: Row(children: [
                        const GuideSahm(size: Space.s64),
                        const SizedBox(width: Space.s12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('العبرة', style: t.titleMedium?.copyWith(color: c.textOnSand)),
                            Text(moral.text, style: t.bodyLarge?.copyWith(color: c.textOnSand)),
                          ]),
                        ),
                      ]),
                    ),
                  SegmentedProgress(total: qs.length, done: _q, label: 'السؤال ${_q + 1} من ${qs.length}'),
                  const SizedBox(height: Space.s16),
                  Text(q.question, style: t.headlineSmall),
                  const SizedBox(height: Space.s16),
                  for (var i = 0; i < q.choices.length; i++) ...[
                    KidsButton(
                      label: q.choices[i],
                      tone: _tried.contains(i) ? KidsTone.sky : KidsTone.sand,
                      onPressed: _tried.contains(i) ? null : () => _choose(event.id, qs, i),
                    ),
                    const SizedBox(height: Space.s12),
                  ],
                  if (_missed)
                    Text('حاول مرة أخرى، أنت قريب!', textAlign: TextAlign.center, style: t.titleMedium?.copyWith(color: c.textPalm)),
                ]),
              ),
            );
          });
        }),
      ),
    );
  }
}

import 'dart:math';

import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Unlocked for the rest of this app session once the gate is passed.
final parentUnlockedProvider = StateProvider<bool>((_) => false);

/// A question written in words, so a young child who can read digits cannot just copy them.
final class GateQuestion {
  const GateQuestion(this.text, this.answer);
  final String text;
  final int answer;

  static const _words = ['صفر', 'واحد', 'اثنان', 'ثلاثة', 'أربعة', 'خمسة', 'ستة', 'سبعة', 'ثمانية', 'تسعة', 'عشرة'];

  /// A different question every time: a + b, or a × b, with a, b in 2–9.
  factory GateQuestion.random([Random? r]) {
    final rnd = r ?? Random.secure();
    final a = 2 + rnd.nextInt(8), b = 2 + rnd.nextInt(8);
    return rnd.nextBool()
        ? GateQuestion('كم يساوي ${_words[a]} زائد ${_words[b]}؟', a + b)
        : GateQuestion('كم يساوي ${_words[a]} في ${_words[b]}؟', a * b);
  }
}

/// P-Lock: shows [child] only after the parental gate is passed.
class ParentGated extends ConsumerStatefulWidget {
  const ParentGated({super.key, required this.child});
  final Widget child;
  @override
  ConsumerState<ParentGated> createState() => _ParentGatedState();
}

class _ParentGatedState extends ConsumerState<ParentGated> {
  GateQuestion _q = GateQuestion.random();
  final _c = TextEditingController();
  bool _wrong = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _submit() {
    if (int.tryParse(_c.text.trim()) == _q.answer) {
      ref.read(parentUnlockedProvider.notifier).state = true;
    } else {
      setState(() {
        _wrong = true;
        _q = GateQuestion.random(); // a new question after every wrong answer
        _c.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(parentUnlockedProvider)) return widget.child;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: 'رجوع', icon: const BackButtonIcon(), onPressed: () => context.canPop() ? context.pop() : context.go('/')),
        title: const Text('للوالدين'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(Space.s24), children: [
            const Icon(Icons.lock_outline, size: Space.s48),
            const SizedBox(height: Space.s16),
            Text('هذا القسم للوالدين', textAlign: TextAlign.center, style: t.headlineSmall),
            const SizedBox(height: Space.s8),
            Text(_q.text, textAlign: TextAlign.center, style: t.titleMedium),
            const SizedBox(height: Space.s16),
            TextField(
              controller: _c,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              autofocus: true,
              decoration: InputDecoration(labelText: 'الجواب بالأرقام', errorText: _wrong ? 'ليس هذا، جرّب السؤال الجديد' : null),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: Space.s16),
            FilledButton(onPressed: _submit, child: const Text('ادخل')),
          ]),
        ),
      ),
    );
  }
}

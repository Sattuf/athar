import 'package:athar_core/athar_core.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';

/// Arabic copy for every [Failure] (UX copy; no stack traces, no red).
String failureCopy(Object error) {
  final f = error is FailureException ? error.failure : null;
  return switch (f) {
    PackMissing() => 'هذا المحتوى غير مثبّت على الجهاز.',
    NotFound() => 'غير متوفر في المحتوى المثبّت.',
    PackCorrupt() || PackRejected() => 'تعذّرت قراءة حزمة المحتوى. أعد تشغيل التطبيق، وإن تكرر فأعد تثبيته.',
    Offline() => 'يحتاج اتصالًا بالإنترنت.',
    StorageFailure() => 'تعذّر الحفظ على الجهاز.',
    null => 'حدث خطأ غير متوقع.',
  };
}

/// Renders an [AsyncValue] with calm loading and error states.
class AsyncView<T> extends StatelessWidget {
  const AsyncView(this.value, {super.key, required this.data, this.sliver = false});
  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final bool sliver;

  @override
  Widget build(BuildContext context) {
    final Widget child = value.when(
      data: data,
      loading: () => const Padding(
        padding: EdgeInsets.all(Space.s48),
        child: Center(child: CircularProgressIndicator(semanticsLabel: 'جارٍ التحميل')),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(Space.s16),
        child: CalmNotice(title: 'غير متوفر', body: failureCopy(e), icon: Icons.inventory_2_outlined),
      ),
    );
    return sliver ? SliverToBoxAdapter(child: child) : child;
  }
}

/// Shown when no approved pack is installed (release build before REV-01).
class NoContentNotice extends StatelessWidget {
  const NoContentNotice({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(Space.s16),
        child: CalmNotice(
          title: 'لا محتوى معتمد بعد',
          body: 'يُعرض المحتوى بعد أن يعتمده المراجع الشرعي. هذا من ضوابط أثَر: لا يصل إليك نص لم يُراجَع.',
          icon: Icons.verified_outlined,
        ),
      );
}

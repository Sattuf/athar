import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../shared/async_view.dart';
import '../../../shared/narration.dart';

/// People of every event, each once, in the Sira's order. Names in calligraphy, never an image (rule 1).
class PeopleScreen extends ConsumerWidget {
  const PeopleScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(leading: const BackOrHome(), title: const Text('الأشخاص')),
        body: AsyncView(ref.watch(eventsProvider), data: (events) {
          if (events.isEmpty) return const NoContentNotice();
          return AsyncView(ref.watch(allPeopleProvider), data: (people) {
            return ListView(padding: const EdgeInsets.all(Space.s16), children: [
              ReadingWidth(
                child: Column(children: [
                  for (final p in people)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.badge_outlined),
                        title: Text(p.name, style: const TextStyle(fontFamily: Fonts.adultDisplay, fontWeight: FontWeight.w700, fontSize: AdultType.bodyLg)),
                        subtitle: p.honorific == null ? null : Text(p.honorific!),
                        trailing: const Icon(Icons.chevron_left),
                        onTap: () => context.push('/adult/person/${p.id}'),
                      ),
                    ),
                ]),
              ),
            ]);
          });
        }),
      );
}

/// A-Person: name in Amiri (no image), honorific, «ورد في» list with refs.
class PersonScreen extends ConsumerWidget {
  const PersonScreen({super.key, required this.personId});
  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).extension<AdultColors>()!;
    final saved = ref.watch(bookmarksProvider).valueOrNull?.contains(personId) ?? false;
    return Scaffold(
      appBar: AppBar(leading: const BackOrHome(), actions: [
        IconButton(
          tooltip: saved ? 'أزل من المحفوظات' : 'احفظ',
          icon: Icon(saved ? Icons.bookmark : Icons.bookmark_outline),
          onPressed: () async {
            final p = ref.read(activeProfileProvider).valueOrNull;
            if (p != null) await ref.read(userDataProvider).bookmarks.toggle(p.id, personId);
          },
        ),
      ]),
      body: AsyncView(ref.watch(personProvider(personId)), data: (p) {
        final items = ref.watch(personItemsProvider(personId));
        return ListView(padding: const EdgeInsets.all(Space.s24), children: [
          ReadingWidth(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: Space.s32),
                decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.decorGold))),
                child: Column(children: [
                  Text(p.name, textAlign: TextAlign.center, style: t.displaySmall),
                  if (p.honorific != null) Text(p.honorific!, style: t.titleMedium?.copyWith(color: c.textGold)),
                ]),
              ),
              const SizedBox(height: Space.s24),
              Text('ورد في', style: t.titleMedium),
              AsyncView(items, data: (list) {
                if (list.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: Space.s12),
                    child: CalmNotice(
                      title: 'الربط بالأخبار قيد الإعداد',
                      body: 'نربط كل شخص بالأخبار التي ورد فيها يدويًا من الكتاب (CNT-03)، ولا نخمّنه بمطابقة النص.',
                      icon: Icons.link_outlined,
                    ),
                  );
                }
                return Column(children: [for (final i in list) NarrationTile(i)]);
              }),
            ]),
          ),
        ]);
      }),
    );
  }
}

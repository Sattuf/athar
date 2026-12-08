import 'package:athar_core/athar_core.dart';
import 'package:athar_design_system/athar_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../shared/async_view.dart';

/// Resolves a bookmarked content id. Ids that no installed pack holds stay listed as «غير متوفر» (DATA_MODEL §1).
final bookmarkTitleProvider = FutureProvider.family<(String, String?), String>((ref, id) async {
  final repo = ref.watch(contentProvider);
  if (await repo.event(id) case Ok(:final value)) return (value.title, '/adult/event/$id');
  if (await repo.person(id) case Ok(:final value)) return (value.name, '/adult/person/$id');
  if (await repo.poem(id) case Ok(:final value)) return (value.title, '/adult/poem/$id');
  if (await repo.item(id) case Ok(:final value)) return (value.text, '/adult/event/${value.eventId}');
  return ('غير متوفر', null);
});

class BookmarksScreen extends ConsumerWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    return SafeArea(
      child: AsyncView(ref.watch(bookmarksProvider), data: (ids) {
        return ListView(padding: const EdgeInsets.all(Space.s16), children: [
          ReadingWidth(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Semantics(header: true, child: Text('المحفوظات', style: t.headlineSmall)),
              const SizedBox(height: Space.s12),
              if (ids.isEmpty)
                const CalmNotice(title: 'لا محفوظات بعد', body: 'احفظ الحدث أو الشخص بعلامة الحفظ أعلى صفحته.', icon: Icons.bookmark_outline),
              for (final id in ids)
                Consumer(builder: (context, ref, _) {
                  final r = ref.watch(bookmarkTitleProvider(id)).valueOrNull;
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.bookmark),
                      title: Text(r?.$1 ?? '…', maxLines: 2, overflow: TextOverflow.ellipsis),
                      enabled: r?.$2 != null,
                      onTap: r?.$2 == null ? null : () => context.push(r!.$2!),
                    ),
                  );
                }),
            ]),
          ),
        ]);
      }),
    );
  }
}

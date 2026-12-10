import 'package:athar_design_system/athar_design_system.dart';
import 'package:athar_user_data/athar_user_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';

/// P-Settings: narrator, speed, reduce motion, theme, text size, downloads, about sources.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final settings = ref.watch(userDataProvider).settings;
    final values = ref.watch(settingsProvider).valueOrNull ?? const {};
    final theme = values[SettingKeys.theme] as String? ?? 'system';
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: 'رجوع', icon: const BackButtonIcon(), onPressed: () => context.go('/parents')),
        title: const Text('الإعدادات'),
      ),
      body: ListView(padding: const EdgeInsets.all(Space.s16), children: [
        ReadingWidth(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('الصوت', style: t.titleMedium),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('الراوي'),
              subtitle: const Text('تسجيلات الراوي البشري قيد الإعداد؛ لا صوت مُصطنع ولا موسيقى.'),
              value: false,
              onChanged: null,
            ),
            Text('سرعة القراءة في القصة', style: t.bodyMedium),
            Slider(
              value: ref.watch(readingSpeedProvider),
              min: .75,
              max: 1.5,
              divisions: 3,
              label: '${ref.watch(readingSpeedProvider)}×',
              onChanged: (v) => settings.write(SettingKeys.readingSpeed, v),
            ),
            const Divider(height: Space.s32),
            Text('العرض', style: t.titleMedium),
            const SizedBox(height: Space.s8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'system', label: Text('حسب الجهاز')),
                ButtonSegment(value: 'light', label: Text('فاتح')),
                ButtonSegment(value: 'dark', label: Text('داكن')),
              ],
              selected: {theme},
              onSelectionChanged: (v) => settings.write(SettingKeys.theme, v.first),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('تقليل الحركة'),
              value: ref.watch(reduceMotionProvider),
              onChanged: (v) => settings.write(SettingKeys.reduceMotion, v),
            ),
            Text('حجم النص', style: t.bodyMedium),
            Slider(
              value: ref.watch(textScaleProvider),
              min: .9,
              max: 1.4,
              divisions: 5,
              label: '${(ref.watch(textScaleProvider) * 100).round()}%',
              onChanged: (v) => settings.write(SettingKeys.textScale, v),
            ),
            const Divider(height: Space.s32),
            Text('المحتوى', style: t.titleMedium),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.download_outlined),
              title: Text('تحديث المحتوى'),
              subtitle: Text('قريبًا: تنزيل الحزم المعتمدة الموقّعة عند الاتصال (ADR-0008). المحتوى الحالي مضمّن ويعمل دون إنترنت.'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.menu_book_outlined),
              title: const Text('عن المصادر والضوابط'),
              onTap: () => context.go('/adult/more'),
            ),
          ]),
        ),
      ]),
    );
  }
}

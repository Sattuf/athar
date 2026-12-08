import 'package:flutter/material.dart';

import '../tokens/athar_tokens.dart';

/// Inline citation marker "1/485". Tap = first of the two taps to the source (opens the source sheet).
class SourceRefMarker extends StatelessWidget {
  const SourceRefMarker({super.key, required this.vol, required this.page, required this.onTap});
  final int vol;
  final int page;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<AdultColors>()!;
    return Semantics(
      button: true,
      label: 'المصدر: الجزء $vol صفحة $page',
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: Sizes.touchAdult, minHeight: Sizes.touchAdult),
          child: Center(
            child: Text('$vol/$page',
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.actionPrimary, decoration: TextDecoration.underline)),
          ),
        ),
      ),
    );
  }
}

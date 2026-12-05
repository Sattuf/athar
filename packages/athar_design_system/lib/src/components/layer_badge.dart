import 'package:flutter/material.dart';

import '../tokens/athar_tokens.dart';

/// Narration layer (طبقة الخبر). Never a judgement of authenticity — see docs/PRODUCT.md §Layers.
enum NarrationLayer { ishaq, hisham, poetry, aqwal }

/// Reference implementation of a design-system component: icon + text + colour + border style,
/// so the badge reads correctly without colour (WCAG 1.4.1). Spec: design canvas board 08.
class LayerBadge extends StatelessWidget {
  const LayerBadge(this.layer, {super.key, this.small = false});
  final NarrationLayer layer;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<AdultColors>()!;
    final (label, color, icon, dashed) = switch (layer) {
      NarrationLayer.ishaq => ('قال ابن إسحاق', c.layerIshaq, Icons.menu_book_outlined, false),
      NarrationLayer.hisham => ('قال ابن هشام', c.layerHisham, Icons.edit_note, false),
      NarrationLayer.poetry => ('شعر', c.layerPoetry, Icons.format_align_justify, false),
      NarrationLayer.aqwal => ('فيه أقوال', c.layerAqwal, Icons.layers_outlined, true),
    };
    // TODO(design-system): replace Material icons with the Athar SVG set (board 07) and draw a real dashed border.
    return Semantics(
      label: 'طبقة الخبر: $label',
      child: Container(
        height: small ? 24 : 28,
        padding: const EdgeInsets.symmetric(horizontal: Space.s8),
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color, width: dashed ? 1.5 : 1),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
        ]),
      ),
    );
  }
}

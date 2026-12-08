import json,re,sys
import os
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
t=json.load(open(os.path.join(ROOT,'design/tokens.json'),encoding='utf-8'))
def camel(k):
    parts=re.split(r'[/\-]',k); return parts[0]+''.join(p[:1].upper()+p[1:] for p in parts[1:])
def hexc(h): return f"Color(0xFF{h[1:].upper()})"
out=["// GENERATED from tokens.json — do not edit by hand. Athar design tokens.\n// Source: design/tokens.json. Regenerate: python3 tools/gen_flutter_tokens.py\nimport 'package:flutter/material.dart';\n"]
for mode in ['adult','kids']:
    L,D=t['color'][mode]['light'],t['color'][mode]['dark']
    keys=sorted(set(L)|set(D))
    cls=f"{mode.capitalize()}Colors"
    out.append(f"/// Color roles for the {mode} identity. Same names in light and dark.\n@immutable\nclass {cls} extends ThemeExtension<{cls}> {{")
    out.append(f"  const {cls}({{"+", ".join(f"required this.{camel(k)}" for k in keys)+"});")
    for k in keys: out.append(f"  final Color {camel(k)}; // {k}")
    for th,a,b in [('light',L,D),('dark',D,L)]:
        out.append(f"\n  static const {th} = {cls}("+", ".join(f"{camel(k)}: {hexc(a.get(k) or b[k])}" for k in keys)+");")
    out.append(f"\n  @override\n  {cls} copyWith() => this;\n\n  @override\n  {cls} lerp(ThemeExtension<{cls}>? other, double t) {{\n    if (other is! {cls}) return this;\n    return {cls}("+", ".join(f"{camel(k)}: Color.lerp({camel(k)}, other.{camel(k)}, t)!" for k in keys)+");\n  }\n}\n")
def block(name,doc,items,typ="double",q=""):
    return f"/// {doc}\nabstract final class {name} {{\n"+"\n".join(f"  static const {typ} {k} = {q}{v}{q};" for k,v in items)+"\n}\n"
out.append(block("Space","Spacing scale (logical px).",[(f"s{k}",v) for k,v in t['space'].items()]))
out.append(block("Radii","Corner radii.",[(camel(k),v) for k,v in t['radius'].items()]))
out.append(block("Sizes","Touch targets and icon metrics.",[(camel(k),v) for k,v in t['size'].items()]))
f=t['font']
out.append(block("Fonts","Font families — bundle the files locally; the app works offline.",[(camel(k),v) for k,v in f['family'].items()],"String","'"))
for m in ['adult','kids']: out.append(block(f"{m.capitalize()}Type",f"Type scale — {m}.",[(camel(k),v) for k,v in f['scale'][m].items()]))
out.append(block("LineHeights","Arabic line heights.",[(camel(k),v) for k,v in f['lineHeight'].items()]))
out.append("""/// Motion. Route every duration through [Motion.of] so 'reduce motion' is honoured.
abstract final class Motion {
  static const adultShort = Duration(milliseconds: 200);
  static const adultLong = Duration(milliseconds: 300);
  static const adultCurve = Curves.easeOut;
  static const kidsShort = Duration(milliseconds: 300);
  static const kidsLong = Duration(milliseconds: 500);
  static const kidsCurve = Curves.easeOutBack;
  static const celebrateMax = Duration(milliseconds: 2000);
  static const reduced = Duration(milliseconds: 150);

  static Duration of(BuildContext context, Duration d) =>
      MediaQuery.of(context).disableAnimations ? reduced : d;
}
""")
open(os.path.join(ROOT,'packages/athar_design_system/lib/src/tokens/athar_tokens.dart'),'w',encoding='utf-8',newline='\n').write("\n".join(out))

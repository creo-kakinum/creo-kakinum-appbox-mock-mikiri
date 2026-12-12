import 'dart:math';

import 'package:flutter/material.dart';

import '../engine.dart';
import '../models.dart';
import '../seed.dart';

// ───────────── デザインの基本 ─────────────
// モチーフ：お店の「値札」と、黄色地に赤文字の「値引きシール」
const kGreen = Color(0xFF0B8A5E); // ブランド（ドラッグストアの緑）
const kGreenDeep = Color(0xFF065C3E);
const kInk = Color(0xFF13211B);
const kRed = Color(0xFFE5383B); // 値下げ
const kTag = Color(0xFFFFD23F); // 値引きシール
const kBlue = Color(0xFF2F6FED);
const kOrange = Color(0xFFF08C00);
const kFont = 'ZenMaru';

const String kAppName = 'ちかトク';
const String kBrand = 'みどりドラッグ';

bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
Color cardColor(BuildContext c) => isDark(c) ? const Color(0xFF18201D) : Colors.white;
Color lineColor(BuildContext c) => isDark(c) ? const Color(0xFF29332F) : const Color(0xFFE6EAE4);
Color mutedColor(BuildContext c) => isDark(c) ? const Color(0xFF97A49E) : const Color(0xFF6B7871);
Color softColor(BuildContext c) => isDark(c) ? const Color(0xFF202A26) : const Color(0xFFF1F4EE);

List<BoxShadow> softShadow(BuildContext c) => isDark(c)
    ? const []
    : [
        BoxShadow(color: const Color(0xFF13211B).withValues(alpha: .06), blurRadius: 18, offset: const Offset(0, 6)),
        BoxShadow(color: const Color(0xFF13211B).withValues(alpha: .04), blurRadius: 2, offset: const Offset(0, 1)),
      ];

IconData catIcon(String cat) {
  switch (cat) {
    case '惣菜・弁当':
      return Icons.lunch_dining_rounded;
    case '生鮮':
      return Icons.set_meal_rounded;
    case 'パン・日配':
      return Icons.bakery_dining_rounded;
    case '医薬品・日用品':
      return Icons.medication_rounded;
    case '化粧品':
      return Icons.spa_rounded;
  }
  return Icons.local_offer_rounded;
}

Color catColor(String cat) {
  switch (cat) {
    case '惣菜・弁当':
      return const Color(0xFFF08C00);
    case '生鮮':
      return const Color(0xFF1C7ED6);
    case 'パン・日配':
      return const Color(0xFFB5762E);
    case '医薬品・日用品':
      return const Color(0xFF0CA678);
    case '化粧品':
      return const Color(0xFFD6336C);
  }
  return kGreen;
}

String catShort(String cat) => cat.replaceFirst('医薬品・', '').replaceFirst('・弁当', '').replaceFirst('・日配', '');

/// 商品のビジュアル（写真の代わり）。撮影済みのときは売場写真らしい濃い背景にする
class CatThumb extends StatelessWidget {
  const CatThumb({super.key, required this.cat, this.size = 56, this.photo = false, this.radius, this.height});
  final String cat;
  final double size;
  final bool photo;
  final double? radius;
  final double? height;
  @override
  Widget build(BuildContext context) {
    final c = catColor(cat);
    final dark = isDark(context);
    final sz = min(size, height ?? size);
    final r = radius ?? sz * .26;
    return ClipRRect(
      borderRadius: BorderRadius.circular(r),
      child: SizedBox(
        width: size,
        height: height ?? size,
        child: CustomPaint(
          painter: _ArtPainter(c, photo, dark),
          child: Stack(children: [
            Center(
              child: Icon(catIcon(cat),
                  size: sz * .46,
                  color: photo ? Colors.white : Color.lerp(c, Colors.black, .08),
                  shadows: photo ? [Shadow(color: Colors.black.withValues(alpha: .25), blurRadius: sz * .08, offset: Offset(0, sz * .03))] : null),
            ),
            if (photo && sz < 140)
              Positioned(
                right: sz * .07,
                bottom: sz * .07,
                child: Container(
                  padding: EdgeInsets.all(max(2, sz * .035)),
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: .28), borderRadius: BorderRadius.circular(99)),
                  child: Icon(Icons.photo_camera_rounded, size: max(9, sz * .13), color: Colors.white),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.c, this.photo, this.dark);
  final Color c;
  final bool photo;
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final base = photo
        ? [Color.lerp(c, Colors.white, .15)!, Color.lerp(c, Colors.black, .25)!]
        : [Color.lerp(c, dark ? const Color(0xFF18201D) : Colors.white, dark ? .78 : .86)!, Color.lerp(c, dark ? const Color(0xFF18201D) : Colors.white, dark ? .62 : .72)!];
    canvas.drawRect(rect, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: base).createShader(rect));
    // 光と影の丸（皿・売場の照明の雰囲気）
    canvas.drawCircle(Offset(size.width * .78, size.height * .18), size.width * .42, Paint()..color = Colors.white.withValues(alpha: photo ? .14 : .35));
    canvas.drawCircle(Offset(size.width * .5, size.height * 1.02), size.width * .5, Paint()..color = (photo ? Colors.black : c).withValues(alpha: photo ? .14 : .08));
  }

  @override
  bool shouldRepaint(covariant _ArtPainter old) => old.c != c || old.photo != photo || old.dark != dark;
}

/// 値引きシール（黄色地・赤文字の丸シール）
class Sticker extends StatelessWidget {
  const Sticker({super.key, required this.percent, this.size = 56, this.angle = -.16});
  final int percent;
  final double size;
  final double angle;
  @override
  Widget build(BuildContext context) {
    final half = percent == 50;
    return Transform.rotate(
      angle: angle,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: kTag,
          shape: BoxShape.circle,
          border: Border.all(color: kRed, width: max(1.5, size * .045)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .18), blurRadius: size * .12, offset: Offset(0, size * .05))],
        ),
        child: Container(
          margin: EdgeInsets.all(size * .06),
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: kRed.withValues(alpha: .35), width: 1)),
          child: Center(
            child: half
                ? Text('半額', style: TextStyle(fontFamily: kFont, color: kRed, fontWeight: FontWeight.w900, fontSize: size * .3, height: 1))
                : Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('$percent%', style: TextStyle(fontFamily: kFont, color: kRed, fontWeight: FontWeight.w900, fontSize: size * .3, height: 1, letterSpacing: -.5)),
                    Text('引き', style: TextStyle(fontFamily: kFont, color: kRed, fontWeight: FontWeight.w900, fontSize: size * .17, height: 1.1)),
                  ]),
          ),
        ),
      ),
    );
  }
}

/// 割引率のバッジ（小さな値引きシール）
class OffBadge extends StatelessWidget {
  const OffBadge({super.key, required this.percent, this.big = false});
  final int percent;
  final bool big;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: big ? 12 : 8, vertical: big ? 5 : 2),
      decoration: BoxDecoration(color: kTag, borderRadius: BorderRadius.circular(99), border: Border.all(color: kRed, width: 1.4)),
      child: Text(percent == 50 ? '半額' : '$percent%引き',
          style: TextStyle(color: kRed, fontWeight: FontWeight.w900, fontSize: big ? 17 : 11.5, height: 1.25)),
    );
  }
}

/// 残り数のドット表示
class StockDots extends StatelessWidget {
  const StockDots({super.key, required this.left, required this.qty, this.size = 7, this.color = kRed});
  final int left;
  final int qty;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) {
    if (qty <= 0) return const SizedBox.shrink();
    if (qty > 10) {
      return SizedBox(
        width: size * 11,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(value: left / qty, minHeight: size * .8, color: color, backgroundColor: color.withValues(alpha: .15)),
        ),
      );
    }
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < qty; i++)
        Container(
          width: size,
          height: size,
          margin: EdgeInsets.only(right: size * .4),
          decoration: BoxDecoration(shape: BoxShape.circle, color: i < left ? color : color.withValues(alpha: .16)),
        ),
    ]);
  }
}

/// 残り時間のチップ（30分を切ると赤）
class TimeChip extends StatelessWidget {
  const TimeChip({super.key, required this.text, this.urgent = false, this.icon = Icons.schedule_rounded});
  final String text;
  final bool urgent;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final c = urgent ? kRed : (isDark(context) ? Colors.white : kInk);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: urgent ? kRed.withValues(alpha: .1) : softColor(context), borderRadius: BorderRadius.circular(99)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: c),
        const SizedBox(width: 3),
        Text(text, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: c, fontFeatures: const [FontFeature.tabularFigures()])),
      ]),
    );
  }
}

/// 値札の形のカード（左端に穴、点線の切り取り線）
class TagCard extends StatelessWidget {
  const TagCard({super.key, required this.child, this.onTap, this.dim = false, this.padding = const EdgeInsets.fromLTRB(22, 12, 12, 12)});
  final Widget child;
  final VoidCallback? onTap;
  final bool dim;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).scaffoldBackgroundColor;
    return Opacity(
      opacity: dim ? .55 : 1,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Stack(clipBehavior: Clip.none, children: [
          DecoratedBox(
            decoration: BoxDecoration(color: cardColor(context), borderRadius: BorderRadius.circular(18), boxShadow: softShadow(context)),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
            ),
          ),
          // 値札の穴と切り取り線
          Positioned(
            left: 6,
            top: 0,
            bottom: 0,
            child: Center(
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle, border: Border.all(color: lineColor(context))),
              ),
            ),
          ),
          Positioned(
            left: 15,
            top: 10,
            bottom: 10,
            child: CustomPaint(size: const Size(1, double.infinity), painter: _DashPainter(lineColor(context))),
          ),
        ]),
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.c);
  final Color c;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = c
      ..strokeWidth = 1.2;
    for (var y = 0.0; y < size.height; y += 6) {
      canvas.drawLine(Offset(0, y), Offset(0, min(size.height, y + 3)), p);
    }
  }

  @override
  bool shouldRepaint(covariant _DashPainter old) => old.c != c;
}

/// 白いカード（影付き）
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color, this.margin = const EdgeInsets.only(bottom: 12), this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final Color? color;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(color: color ?? cardColor(context), borderRadius: BorderRadius.circular(20), boxShadow: color == null ? softShadow(context) : null),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// 丸いアイコン（設定・一覧の先頭）
class IconDot extends StatelessWidget {
  const IconDot(this.icon, {super.key, this.color = kGreen, this.size = 38});
  final IconData icon;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(size * .32)),
      child: Icon(icon, color: color, size: size * .55),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = kGreen, this.icon, this.solid = false});
  final String text;
  final Color color;
  final IconData? icon;
  final bool solid;
  @override
  Widget build(BuildContext context) {
    final fg = solid ? Colors.white : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: solid ? color : color.withValues(alpha: .12), borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 13, color: fg), const SizedBox(width: 3)],
        Text(text, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: fg)),
      ]),
    );
  }
}

Color statusColor(Deal d) {
  switch (d.status) {
    case 'active':
      return kRed;
    case 'scheduled':
      return kBlue;
    case 'soldout':
      return Colors.grey;
  }
  return Colors.grey;
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing, this.sub});
  final String text;
  final Widget? trailing;
  final String? sub;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(text, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, letterSpacing: .2)),
            if (sub != null) Text(sub!, style: TextStyle(fontSize: 12, color: mutedColor(context))),
          ]),
        ),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

class Metric extends StatelessWidget {
  const Metric(this.label, this.value, {super.key, this.sub, this.color, this.icon});
  final String label;
  final String value;
  final String? sub;
  final Color? color;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 10, 10),
      decoration: BoxDecoration(color: cardColor(context), borderRadius: BorderRadius.circular(16), boxShadow: softShadow(context)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
        Row(children: [
          if (icon != null) ...[Icon(icon, size: 14, color: color ?? mutedColor(context)), const SizedBox(width: 4)],
          Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: mutedColor(context), fontWeight: FontWeight.w700))),
        ]),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color, height: 1.15, fontFeatures: const [FontFeature.tabularFigures()])),
        ),
        if (sub != null) Text(sub!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: mutedColor(context))),
      ]),
    );
  }
}

/// 抽出の内訳（全会員 → 配信対象）の表示
class FunnelView extends StatelessWidget {
  const FunnelView({super.key, required this.rows, this.blocked = ''});
  final List<(String, int)> rows;
  final String blocked;

  static List<(String, int)> fromExtraction(Extraction e) => [
        ('対象の会員', e.total),
        ('通知を許可', e.notif),
        ('配信エリア内／お気に入り', e.area),
        ('アレルゲン除外後', e.area - e.allergy),
        ('興味カテゴリ／ほしいもの一致', e.cat),
        ('受け取り時間帯の内', e.time),
        ('1日の受信上限の内', e.cap),
      ];

  static List<(String, int)> fromFunnel(Funnel f) => [
        ('対象の会員', f.total),
        ('通知を許可', f.notif),
        ('配信エリア内／お気に入り', f.area),
        ('アレルゲン除外後', f.area - f.allergy),
        ('興味カテゴリ／ほしいもの一致', f.cat),
        ('受け取り時間帯の内', f.time),
        ('1日の受信上限の内', f.cap),
        ('配信した人数', f.sent),
      ];

  @override
  Widget build(BuildContext context) {
    final top = rows.isEmpty ? 1 : max(1, rows.first.$2);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < rows.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(children: [
            SizedBox(width: 168, child: Text(rows[i].$1, style: const TextStyle(fontSize: 12.5))),
            Expanded(
              child: LayoutBuilder(
                builder: (context, cs) => Stack(children: [
                  Container(height: 22, decoration: BoxDecoration(color: Theme.of(context).dividerColor.withValues(alpha: .5), borderRadius: BorderRadius.circular(6))),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    height: 22,
                    width: cs.maxWidth * rows[i].$2 / top,
                    decoration: BoxDecoration(color: i == rows.length - 1 ? kGreen : kGreen.withValues(alpha: .35 + i * .08), borderRadius: BorderRadius.circular(6)),
                  ),
                  Positioned.fill(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Text('${rows[i].$2}人', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      if (blocked.isNotEmpty)
        Container(
          margin: const EdgeInsets.only(top: 4),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: kOrange.withValues(alpha: .12), borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            const Icon(Icons.info_outline, color: kOrange, size: 18),
            const SizedBox(width: 6),
            Expanded(child: Text(blocked, style: const TextStyle(fontSize: 12.5, color: kOrange, fontWeight: FontWeight.w700))),
          ]),
        ),
    ]);
  }
}

/// 架空の町の地図（店舗・ジオフェンス・会員・自分の位置）。実際の地図サービスは使わない
class TownMap extends StatelessWidget {
  const TownMap({
    super.key,
    required this.s,
    this.showMembers = false,
    this.focusStore,
    this.radius,
    this.targets = const [],
    this.routeTo,
    this.onTapWorld,
    this.onTapStore,
    this.memberColor,
    this.showMe = true,
    this.showCommute = false,
  });
  final AppState s;
  final bool showMembers;
  final String? focusStore;
  final int? radius;
  final List<String> targets;
  final String? routeTo;
  final void Function(double x, double y)? onTapWorld;
  final void Function(Store st)? onTapStore;
  final Color Function(Member m)? memberColor;
  final bool showMe;
  final bool showCommute;

  static const double w = 3000;
  static const double h = 2400;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AspectRatio(
      aspectRatio: w / h,
      child: LayoutBuilder(builder: (context, cs) {
        final k = cs.maxWidth / w;
        return GestureDetector(
          onTapUp: (e) {
            final x = e.localPosition.dx / k;
            final y = e.localPosition.dy / k;
            if (onTapStore != null) {
              for (final st in s.stores) {
                if (distXY(x, y, st.x, st.y) < 140) {
                  onTapStore!(st);
                  return;
                }
              }
            }
            onTapWorld?.call(x, y);
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: CustomPaint(
              size: Size(cs.maxWidth, cs.maxWidth * h / w),
              painter: _MapPainter(this, k, dark),
            ),
          ),
        );
      }),
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.m, this.k, this.dark);
  final TownMap m;
  final double k;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final s = m.s;
    final bg = dark ? const Color(0xFF1A221F) : const Color(0xFFEDF2EA);
    canvas.drawRect(Offset.zero & size, Paint()..color = bg);
    // 公園と川
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(450 * k, 180 * k, 420 * k, 300 * k), Radius.circular(30 * k)),
        Paint()..color = (dark ? const Color(0xFF23402F) : const Color(0xFFCFEBD7)));
    final river = Path()
      ..moveTo(0, 1950 * k)
      ..cubicTo(800 * k, 1800 * k, 1600 * k, 2150 * k, 3000 * k, 1900 * k);
    canvas.drawPath(river, Paint()
      ..color = (dark ? const Color(0xFF1E3550) : const Color(0xFFBFDBF7))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 90 * k);
    // 道路
    final road = Paint()
      ..color = dark ? const Color(0xFF2C3833) : Colors.white
      ..strokeWidth = 34 * k;
    final small = Paint()
      ..color = dark ? const Color(0xFF26302C) : const Color(0xFFFAFCFB)
      ..strokeWidth = 16 * k;
    for (var x = 250.0; x < 3000; x += 500) {
      canvas.drawLine(Offset(x * k, 0), Offset(x * k, size.height), small);
    }
    for (var y = 250.0; y < 2400; y += 500) {
      canvas.drawLine(Offset(0, y * k), Offset(size.width, y * k), small);
    }
    canvas.drawLine(Offset(0, 1200 * k), Offset(size.width, 760 * k), road);
    canvas.drawLine(Offset(1500 * k, 0), Offset(1500 * k, size.height), road);
    // 線路と駅
    final rail = Paint()
      ..color = dark ? const Color(0xFF5C6B65) : const Color(0xFF8A9A92)
      ..strokeWidth = 10 * k;
    canvas.drawLine(Offset(0, 1380 * k), Offset(size.width, 1380 * k), rail);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(1500 * k, 1380 * k), width: 300 * k, height: 70 * k), Radius.circular(12 * k)),
        Paint()..color = (dark ? const Color(0xFF55615C) : const Color(0xFF6C7A73)));
    _text(canvas, 'みどり台駅', Offset(1500 * k, 1450 * k), 44 * k, dark ? Colors.white70 : const Color(0xFF4A5751));

    // ジオフェンス（店舗の周辺エリア）
    for (final st in s.stores) {
      final focus = m.focusStore == st.id;
      final r = focus && m.radius != null ? m.radius!.toDouble() : st.radius.toDouble();
      canvas.drawCircle(Offset(st.x * k, st.y * k), r * k, Paint()..color = kGreen.withValues(alpha: focus ? .16 : .06));
      canvas.drawCircle(
          Offset(st.x * k, st.y * k),
          r * k,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = focus ? 2.5 : 1
            ..color = kGreen.withValues(alpha: focus ? .9 : .35));
    }

    // 会員
    if (m.showMembers) {
      for (final mem in s.members) {
        if (isPersona(mem.id)) continue;
        final hit = m.targets.contains(mem.id);
        final col = m.memberColor?.call(mem) ?? (hit ? kOrange : (dark ? const Color(0xFF7F8C86) : const Color(0xFF9AA8A1)));
        canvas.drawCircle(Offset(mem.x * k, mem.y * k), (hit ? 4.5 : 3.2), Paint()..color = col);
      }
    }

    // 道順
    final me = s.members.firstWhere((x) => x.id == s.meId);
    if (m.showCommute || me.commute) {
      final a = Offset(me.ox * k, me.oy * k), b = Offset(me.hx * k, me.hy * k);
      canvas.drawLine(a, b, Paint()
        ..color = kOrange.withValues(alpha: .18)
        ..strokeWidth = 400 * 2 * k
        ..strokeCap = StrokeCap.round);
      canvas.drawLine(a, b, Paint()
        ..color = kOrange
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round);
      _text(canvas, '会社', a + const Offset(0, 6), 11, kOrange, bold: true, halo: bg);
      _text(canvas, '自宅', b + const Offset(0, 6), 11, kOrange, bold: true, halo: bg);
    }
    if (m.routeTo != null) {
      final st = s.stores.firstWhere((x) => x.id == m.routeTo);
      final p = Path()
        ..moveTo(me.x * k, me.y * k)
        ..lineTo(me.x * k, st.y * k)
        ..lineTo(st.x * k, st.y * k);
      canvas.drawPath(
          p,
          Paint()
            ..color = kBlue
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round);
    }

    // 店舗（しずく形のピン＋店名の札）
    for (final st in s.stores) {
      final c = Offset(st.x * k, st.y * k);
      final live = s.deals.where((d) => d.storeId == st.id && d.status == 'active').length;
      final col = st.listed ? kGreen : Colors.grey;
      final head = c + const Offset(0, -22);
      final pin = Path()
        ..moveTo(c.dx, c.dy)
        ..quadraticBezierTo(c.dx - 9, c.dy - 10, head.dx - 13, head.dy + 3)
        ..arcToPoint(Offset(head.dx + 13, head.dy + 3), radius: const Radius.circular(14), largeArc: true)
        ..quadraticBezierTo(c.dx + 9, c.dy - 10, c.dx, c.dy)
        ..close();
      canvas.drawShadow(pin, Colors.black, 3, false);
      canvas.drawPath(pin, Paint()..color = col);
      canvas.drawCircle(head, 7.5, Paint()..color = Colors.white);
      canvas.drawCircle(head, 4, Paint()..color = col);
      final label = st.name.replaceFirst('$kBrand ', '');
      final tp = TextPainter(text: TextSpan(text: label, style: TextStyle(fontFamily: kFont, fontSize: 11, fontWeight: FontWeight.w800, color: dark ? Colors.white : kInk)), textDirection: TextDirection.ltr)..layout();
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(0, 12 + tp.height / 2), width: tp.width + 12, height: tp.height + 5), const Radius.circular(99));
      canvas.drawRRect(r, Paint()..color = (dark ? const Color(0xEE18201D) : const Color(0xEEFFFFFF)));
      tp.paint(canvas, Offset(c.dx - tp.width / 2, c.dy + 14.5));
      if (live > 0) {
        final b = head + const Offset(14, -12);
        canvas.drawCircle(b, 10, Paint()..color = kRed);
        canvas.drawCircle(b, 10, Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
        _text(canvas, '$live', b + const Offset(0, -7.5), 11.5, Colors.white, bold: true);
      }
    }

    // 自分
    if (m.showMe) {
      final c = Offset(me.x * k, me.y * k);
      final fresh = me.loc && !s.me.locFrozen;
      final col = fresh ? kBlue : Colors.grey;
      if (me.loc) canvas.drawCircle(c, me.distance * k, Paint()
        ..color = col.withValues(alpha: .5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1);
      canvas.drawCircle(c, 20, Paint()..color = col.withValues(alpha: .18));
      canvas.drawCircle(c, 9, Paint()..color = Colors.white);
      canvas.drawCircle(c, 6.5, Paint()..color = col);
    }
  }

  void _text(Canvas canvas, String t, Offset center, double size, Color color, {bool bold = false, Color? halo}) {
    final style = TextStyle(fontFamily: kFont, fontSize: size, color: color, fontWeight: bold ? FontWeight.w800 : FontWeight.w600);
    if (halo != null) {
      final tpH = TextPainter(
          text: TextSpan(
              text: t,
              style: style.copyWith(
                  foreground: Paint()
                    ..style = PaintingStyle.stroke
                    ..strokeWidth = 4
                    ..color = halo)),
          textDirection: TextDirection.ltr)
        ..layout();
      tpH.paint(canvas, Offset(center.dx - tpH.width / 2, center.dy));
    }
    final tp = TextPainter(text: TextSpan(text: t, style: style), textDirection: TextDirection.ltr)..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy));
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) => true;
}

/// 会員証のバーコード（会員番号から作る模様。実在の規格ではない）
class FakeBarcode extends StatelessWidget {
  const FakeBarcode({super.key, required this.code, this.height = 70});
  final String code;
  final double height;
  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size(double.infinity, height), painter: _BarPainter(code));
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter(this.code);
  final String code;
  @override
  void paint(Canvas canvas, Size size) {
    final rnd = Random(code.hashCode);
    final bars = <double>[];
    var total = 0.0;
    while (total < 200) {
      final v = 1.0 + rnd.nextInt(4);
      bars.add(v);
      total += v;
    }
    final unit = size.width / total;
    var x = 0.0;
    final p = Paint()..color = Colors.black;
    for (var i = 0; i < bars.length; i++) {
      if (i.isEven) canvas.drawRect(Rect.fromLTWH(x, 0, bars[i] * unit, size.height), p);
      x += bars[i] * unit;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 価格の表示（元値に取り消し線 → 値下げ後）
class PriceLine extends StatelessWidget {
  const PriceLine({super.key, required this.d, this.big = false});
  final Deal d;
  final bool big;
  @override
  Widget build(BuildContext context) {
    if (!d.isMikiri) {
      return Text('対象商品がレジで${d.percent}%引き', style: TextStyle(fontSize: big ? 18 : 13.5, fontWeight: FontWeight.w900, color: kRed));
    }
    const tab = [FontFeature.tabularFigures()];
    return Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: 6, children: [
      Padding(
        padding: EdgeInsets.only(bottom: big ? 5 : 2),
        child: Text(yen(d.price), style: TextStyle(fontSize: big ? 15 : 12, color: mutedColor(context), decoration: TextDecoration.lineThrough, fontFeatures: tab)),
      ),
      Text.rich(
        TextSpan(children: [
          TextSpan(text: yen(d.sale).replaceAll('円', ''), style: TextStyle(fontSize: big ? 38 : 22, fontWeight: FontWeight.w900, color: kRed, height: 1, letterSpacing: -.5, fontFeatures: tab)),
          TextSpan(text: '円', style: TextStyle(fontSize: big ? 16 : 12, fontWeight: FontWeight.w900, color: kRed)),
        ]),
      ),
      Padding(
        padding: EdgeInsets.only(bottom: big ? 5 : 2),
        child: Text('税込', style: TextStyle(fontSize: 10, color: mutedColor(context))),
      ),
    ]);
  }
}

/// iOS風の権限ダイアログ（実際のOSの権限は使わない）
Future<bool?> osDialog(BuildContext context, {required String title, required String body, required String yes, required String no}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => Dialog(
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xF0303033) : const Color(0xF2F2F2F2),
      insetPadding: const EdgeInsets.symmetric(horizontal: 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
            child: Column(children: [
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 6),
              Text(body, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
            ]),
          ),
          const Divider(height: 1),
          SizedBox(
            height: 46,
            width: double.infinity,
            child: TextButton(onPressed: () => Navigator.pop(context, true), child: Text(yes, style: const TextStyle(color: kBlue, fontSize: 16))),
          ),
          const Divider(height: 1),
          SizedBox(
            height: 46,
            width: double.infinity,
            child: TextButton(onPressed: () => Navigator.pop(context, false), child: Text(no, style: const TextStyle(color: kBlue, fontSize: 16, fontWeight: FontWeight.w400))),
          ),
        ]),
      ),
    ),
  );
}

/// アプリのロゴ（値札の形）
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 72});
  final double size;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * .26),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .15), blurRadius: size * .2, offset: Offset(0, size * .06))],
      ),
      child: Stack(alignment: Alignment.center, children: [
        Icon(Icons.location_on, size: size * .72, color: kGreen),
        Positioned(
          top: size * .2,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: size * .06, vertical: size * .01),
            decoration: BoxDecoration(color: kRed, borderRadius: BorderRadius.circular(size * .06)),
            child: Text('%', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: size * .2, height: 1.1)),
          ),
        ),
      ]),
    );
  }
}

/// ジオフェンスの輪の模様（見出し・会員証の背景）
class RingsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: .06)
      ..strokeWidth = 10;
    for (var x = -60.0; x < size.width + 60; x += 70) {
      canvas.drawLine(Offset(x, 0), Offset(x + 40, size.height), grid);
    }
    for (var i = 1; i <= 4; i++) {
      canvas.drawCircle(
          c,
          i * 46.0,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = Colors.white.withValues(alpha: .3 - i * .05));
    }
    canvas.drawCircle(c, 92, Paint()..color = Colors.white.withValues(alpha: .07));
    final dot = Paint()..color = kTag;
    for (final o in const [Offset(-120, -40), Offset(110, 60), Offset(-60, 80), Offset(70, -90)]) {
      canvas.drawCircle(c + o, 5, dot);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 何もないときの表示
class Empty extends StatelessWidget {
  const Empty({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 26),
      child: Column(children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: softColor(context), shape: BoxShape.circle),
          child: Icon(icon, size: 30, color: mutedColor(context)),
        ),
        const SizedBox(height: 10),
        Text(text, textAlign: TextAlign.center, style: TextStyle(color: mutedColor(context), height: 1.7, fontSize: 13)),
      ]),
    );
  }
}

/// 時間帯別の値下げ件数（棒グラフ）。値下げが多い上位3つを強調
class PeakChart extends StatelessWidget {
  const PeakChart({super.key, required this.st, this.nowHour = -1, this.dark = false});
  final Store st;
  final int nowHour;
  final bool dark;
  @override
  Widget build(BuildContext context) {
    final from = st.openMin ~/ 60;
    final to = (st.closeMin + 59) ~/ 60;
    final mx = st.hist.reduce((a, b) => a > b ? a : b).clamp(1, 999);
    final pk = peakHours(st);
    final muted = dark ? Colors.white54 : mutedColor(context);
    return SizedBox(
      height: 96,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var h = from; h < to; h++)
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              if (pk.contains(h)) Text('${st.hist[h]}', style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: kRed)),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                height: 4 + 60 * st.hist[h] / mx,
                decoration: BoxDecoration(
                  color: pk.contains(h) ? kRed : (dark ? Colors.white24 : kGreen.withValues(alpha: .35)),
                  borderRadius: BorderRadius.circular(3),
                  border: h == nowHour ? Border.all(color: kBlue, width: 2) : null,
                ),
              ),
              const SizedBox(height: 3),
              Text(h % 2 == 0 ? '$h' : '', style: TextStyle(fontSize: 9.5, color: h == nowHour ? kBlue : muted, fontWeight: FontWeight.w800)),
            ]),
          ),
      ]),
    );
  }
}

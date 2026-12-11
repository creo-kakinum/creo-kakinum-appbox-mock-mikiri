import 'dart:math';

import 'package:flutter/material.dart';

import '../engine.dart';
import '../models.dart';
import '../seed.dart';

const kGreen = Color(0xFF0E9F6E);
const kInk = Color(0xFF14201B);
const kRed = Color(0xFFE03131);
const kTag = Color(0xFFFFD43B);
const kBlue = Color(0xFF2F6FED);
const kOrange = Color(0xFFF08C00);

const String kAppName = 'ちかトク';
const String kBrand = 'みどりドラッグ';

IconData catIcon(String cat) {
  switch (cat) {
    case '惣菜・弁当':
      return Icons.lunch_dining;
    case '生鮮':
      return Icons.set_meal;
    case 'パン・日配':
      return Icons.bakery_dining;
    case '医薬品・日用品':
      return Icons.medication;
    case '化粧品':
      return Icons.face_retouching_natural;
  }
  return Icons.local_offer;
}

Color catColor(String cat) {
  switch (cat) {
    case '惣菜・弁当':
      return const Color(0xFFF59F00);
    case '生鮮':
      return const Color(0xFF1C7ED6);
    case 'パン・日配':
      return const Color(0xFFB07A3B);
    case '医薬品・日用品':
      return const Color(0xFF12B886);
    case '化粧品':
      return const Color(0xFFE64980);
  }
  return kGreen;
}

/// 商品の絵（写真の代わり。撮影済みのときは「写真」らしい背景にする）
class CatThumb extends StatelessWidget {
  const CatThumb({super.key, required this.cat, this.size = 56, this.photo = false});
  final String cat;
  final double size;
  final bool photo;
  @override
  Widget build(BuildContext context) {
    final c = catColor(cat);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: photo ? [c.withValues(alpha: .35), c.withValues(alpha: .85)] : [c.withValues(alpha: .12), c.withValues(alpha: .22)],
        ),
      ),
      child: Stack(children: [
        Center(child: Icon(catIcon(cat), size: size * .5, color: photo ? Colors.white : c)),
        if (photo)
          Positioned(
            right: 4,
            bottom: 4,
            child: Icon(Icons.photo_camera, size: max(10, size * .18), color: Colors.white70),
          ),
      ]),
    );
  }
}

/// 割引率のバッジ
class OffBadge extends StatelessWidget {
  const OffBadge({super.key, required this.percent, this.big = false});
  final int percent;
  final bool big;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: big ? 12 : 8, vertical: big ? 6 : 3),
      decoration: BoxDecoration(color: kRed, borderRadius: BorderRadius.circular(8)),
      child: Text(percent >= 50 && percent < 51 ? '半額' : '$percent%引き',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: big ? 18 : 12)),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = kGreen, this.icon});
  final String text;
  final Color color;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 13, color: color), const SizedBox(width: 3)],
        Text(text, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color)),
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
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
      child: Row(children: [
        Expanded(child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

class Metric extends StatelessWidget {
  const Metric(this.label, this.value, {super.key, this.sub, this.color});
  final String label;
  final String value;
  final String? sub;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 11.5, color: Colors.grey, fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
        ),
        if (sub != null) Text(sub!, style: const TextStyle(fontSize: 11, color: Colors.grey)),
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
        ('興味カテゴリが一致', e.cat),
        ('受け取り時間帯の内', e.time),
        ('1日の受信上限の内', e.cap),
      ];

  static List<(String, int)> fromFunnel(Funnel f) => [
        ('対象の会員', f.total),
        ('通知を許可', f.notif),
        ('配信エリア内／お気に入り', f.area),
        ('興味カテゴリが一致', f.cat),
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
            SizedBox(width: 150, child: Text(rows[i].$1, style: const TextStyle(fontSize: 12.5))),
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
    final bg = dark ? const Color(0xFF1B2420) : const Color(0xFFEFF5F1);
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
        if (mem.id == kMeId) continue;
        final hit = m.targets.contains(mem.id);
        final col = m.memberColor?.call(mem) ?? (hit ? kOrange : (dark ? const Color(0xFF7F8C86) : const Color(0xFF9AA8A1)));
        canvas.drawCircle(Offset(mem.x * k, mem.y * k), (hit ? 4.5 : 3.2), Paint()..color = col);
      }
    }

    // 道順
    final me = s.members.firstWhere((x) => x.id == kMeId);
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

    // 店舗
    for (final st in s.stores) {
      final c = Offset(st.x * k, st.y * k);
      final live = s.deals.where((d) => d.storeId == st.id && d.status == 'active').length;
      canvas.drawCircle(c, 15, Paint()..color = st.listed ? kGreen : Colors.grey);
      canvas.drawCircle(c, 15, Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
      _text(canvas, 'M', c + const Offset(0, -8), 15, Colors.white, bold: true);
      _text(canvas, st.name.replaceFirst('$kBrand ', ''), c + const Offset(0, 18), 12, dark ? Colors.white : kInk, bold: true, halo: bg);
      if (live > 0) {
        final b = c + const Offset(14, -14);
        canvas.drawCircle(b, 10, Paint()..color = kRed);
        _text(canvas, '$live', b + const Offset(0, -7.5), 12, Colors.white, bold: true);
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
    final style = TextStyle(fontSize: size, color: color, fontWeight: bold ? FontWeight.w800 : FontWeight.w600);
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
      return Text('対象商品がレジで${d.percent}%引き', style: TextStyle(fontSize: big ? 18 : 13, fontWeight: FontWeight.w800, color: kRed));
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Text(yen(d.price), style: TextStyle(fontSize: big ? 15 : 12, color: Colors.grey, decoration: TextDecoration.lineThrough)),
      const SizedBox(width: 4),
      Icon(Icons.arrow_forward, size: big ? 16 : 12, color: Colors.grey),
      const SizedBox(width: 4),
      Text(yen(d.sale), style: TextStyle(fontSize: big ? 30 : 19, fontWeight: FontWeight.w900, color: kRed, height: 1)),
      const Text(' 税込', style: TextStyle(fontSize: 10, color: Colors.grey)),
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

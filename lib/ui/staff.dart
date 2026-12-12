import 'dart:async';

import 'package:flutter/material.dart';

import '../controller.dart';
import '../engine.dart';
import '../models.dart';
import '../seed.dart';
import 'common.dart';

/// 店員アプリ（店舗のスマホ・ハンディ端末で使う見切り品登録）
class StaffApp extends StatelessWidget {
  const StaffApp({super.key, required this.c, required this.navKey});
  final AppController c;
  final GlobalKey<NavigatorState> navKey;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        if (c.s.staffId.isEmpty) return _StaffLogin(c: c);
        return Navigator(key: navKey, onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => StaffHome(c: c)));
      },
    );
  }
}

class _StaffLogin extends StatefulWidget {
  const _StaffLogin({required this.c});
  final AppController c;
  @override
  State<_StaffLogin> createState() => _StaffLoginState();
}

class _StaffLoginState extends State<_StaffLogin> {
  final id = TextEditingController(text: 'S101');
  final pin = TextEditingController(text: kStaffPin);
  String? err;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kInk,
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(24), children: [
          const SizedBox(height: 40),
          Center(
            child: Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(color: kTag, borderRadius: BorderRadius.circular(22)),
              child: const Icon(Icons.qr_code_scanner_rounded, color: kInk, size: 40),
            ),
          ),
          const SizedBox(height: 18),
          const Text('値下げ登録', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white)),
          const Text('$kBrand 店舗スタッフ用', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontWeight: FontWeight.w700)),
          const SizedBox(height: 30),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: cardColor(context), borderRadius: BorderRadius.circular(24)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextField(controller: id, decoration: const InputDecoration(labelText: '従業員番号', prefixIcon: Icon(Icons.badge_rounded))),
              const SizedBox(height: 12),
              TextField(controller: pin, obscureText: true, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'PIN（4桁）', prefixIcon: Icon(Icons.pin_rounded))),
              if (err != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(err!, style: const TextStyle(color: kRed, fontWeight: FontWeight.w800))),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => setState(() => err = widget.c.staffLogin(id.text, pin.text)),
                child: const Text('ログイン'),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class StaffHome extends StatelessWidget {
  const StaffHome({super.key, required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final s = c.s;
        final st = storeById(s, s.staffStore);
        final today = dayKey(s.now);
        final mine = s.deals.where((d) => d.storeId == st.id && dayKey(d.createdAt) == today).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final open = mine.where((d) => d.status == 'active' || d.status == 'scheduled').toList();
        final closed = mine.where((d) => !(d.status == 'active' || d.status == 'scheduled')).toList();
        final e = effectOf(mine);
        return Scaffold(
          body: ListView(padding: EdgeInsets.zero, children: [
            // 店舗のヘッダー
            Container(
              color: kInk,
              padding: EdgeInsets.fromLTRB(18, MediaQuery.of(context).padding.top + 12, 8, 22),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: kTag, borderRadius: BorderRadius.circular(6)),
                    child: const Text('値下げ登録', style: TextStyle(color: kInk, fontWeight: FontWeight.w900, fontSize: 11)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(c.staffName, style: const TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w700))),
                  IconButton(onPressed: c.staffLogout, icon: const Icon(Icons.logout_rounded, color: Colors.white70), tooltip: 'ログアウト'),
                ]),
                PopupMenuButton<String>(
                  tooltip: '店舗を切り替える',
                  position: PopupMenuPosition.under,
                  onSelected: c.staffSwitchStore,
                  itemBuilder: (_) => [for (final x in s.stores) CheckedPopupMenuItem(value: x.id, checked: x.id == st.id, child: Text(x.name))],
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(child: Text(st.name.replaceFirst('$kBrand ', ''), overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900))),
                    const Icon(Icons.expand_more_rounded, color: Colors.white70),
                  ]),
                ),
                const SizedBox(height: 4),
                Text('${dateLabel(s.now)} ${hm(s.now)}・営業 ${minLabel(st.openMin)}〜${minLabel(st.closeMin)}', style: const TextStyle(color: Colors.white60, fontSize: 12.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                Row(children: [
                  const Text('本日の配信', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 8),
                  for (var i = 0; i < s.rules.storeDailyCap; i++)
                    Container(
                      width: 16,
                      height: 6,
                      margin: const EdgeInsets.only(right: 3),
                      decoration: BoxDecoration(color: i < storeSentToday(s, st.id) ? kTag : Colors.white24, borderRadius: BorderRadius.circular(9)),
                    ),
                  const SizedBox(width: 4),
                  Text('${storeSentToday(s, st.id)} / ${s.rules.storeDailyCap}回', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                ]),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (staffReminder(s, st.id) != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: kTag.withValues(alpha: .25), borderRadius: BorderRadius.circular(14), border: Border.all(color: kOrange.withValues(alpha: .5))),
                child: Row(children: [
                  const Icon(Icons.alarm_rounded, color: kOrange),
                  const SizedBox(width: 10),
                  Expanded(child: Text(staffReminder(s, st.id)!, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, height: 1.5))),
                ]),
              ),
            Row(children: [
              Expanded(
                child: _BigButton(
                  icon: Icons.qr_code_scanner_rounded,
                  title: '見切り品を登録',
                  sub: 'バーコードを読んで値下げ',
                  color: kRed,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => RegisterMikiriPage(c: c))),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BigButton(
                  icon: Icons.bolt_rounded,
                  title: 'タイムセール',
                  sub: 'カテゴリ全品・予約も可',
                  color: kBlue,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => RegisterTimesalePage(c: c))),
                ),
              ),
            ]),
            const SectionTitle('値下げが多い時間帯（過去14日）', sub: 'この時間の前に売場を回って、見切り品を登録'),
            Panel(padding: const EdgeInsets.fromLTRB(12, 14, 12, 10), child: PeakChart(st: st, nowHour: DateTime.fromMillisecondsSinceEpoch(s.now).hour)),
            const SectionTitle('今日の効果（この店舗）'),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: .9,
              children: [
                Metric('配信', '${e.sent}人'),
                Metric('開封', '${e.opened}人', sub: '${(e.openRate * 100).round()}%'),
                Metric('来店', '${e.visited}人', sub: '${(e.visitRate * 100).round()}%'),
                Metric('販売', '${e.sold}点', sub: yen(e.recovered)),
              ],
            ),
            SectionTitle('掲載中・予約中', trailing: Text('${open.length}件', style: TextStyle(color: mutedColor(context), fontWeight: FontWeight.w800))),
            if (open.isEmpty) const Empty(icon: Icons.sell_outlined, text: '掲載中の値下げはありません。\n売場の見切り品を登録すると、近くの会員にすぐ届きます。'),
            for (final d in open) _StaffDealTile(c: c, d: d),
            if (closed.isNotEmpty) ...[
              const SectionTitle('終了・完売'),
              for (final d in closed) _StaffDealTile(c: c, d: d),
            ],
              ]),
            ),
          ]),
        );
      },
    );
  }
}

class _BigButton extends StatelessWidget {
  const _BigButton({required this.icon, required this.title, required this.sub, required this.color, required this.onTap});
  final IconData icon;
  final String title;
  final String sub;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: color.withValues(alpha: .35), blurRadius: 18, offset: const Offset(0, 8))]),
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(children: [
            Positioned(right: -18, bottom: -22, child: Icon(icon, size: 110, color: Colors.white.withValues(alpha: .12))),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .2), borderRadius: BorderRadius.circular(13)),
                  child: Icon(icon, color: Colors.white, size: 26),
                ),
                const SizedBox(height: 28),
                Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
                Text(sub, style: const TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w700)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _StaffDealTile extends StatelessWidget {
  const _StaffDealTile({required this.c, required this.d});
  final AppController c;
  final Deal d;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final live = d.status == 'active';
    return TagCard(
      dim: !live && d.status != 'scheduled',
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StaffDealPage(c: c, id: d.id))),
      child: Row(children: [
        SizedBox(
          width: 58,
          height: 58,
          child: Stack(clipBehavior: Clip.none, children: [
            CatThumb(cat: d.cat, photo: d.photo, size: 58, radius: 14),
            if (d.isMikiri && live) Positioned(right: -8, top: -8, child: Sticker(percent: d.percent, size: 32, angle: .15)),
          ]),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(d.isMikiri ? d.title : dealHeadline(d), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5)),
            const SizedBox(height: 3),
            Text(
              d.status == 'scheduled'
                  ? '${hm(d.startAt)}開始・開始時に自動配信'
                  : '配信${d.sentTo.length}人・来店${d.visited}人${d.keeps.isNotEmpty ? '・キープ${d.keeps.length}' : ''}',
              style: TextStyle(fontSize: 12, color: mutedColor(context), fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 5),
            Row(children: [
              if (d.isMikiri && d.status != 'scheduled') ...[StockDots(left: d.left, qty: d.qty, size: 6), Text('残り${d.left}', style: const TextStyle(fontSize: 11, color: kRed, fontWeight: FontWeight.w900))],
              const Spacer(),
              if (live) TimeChip(text: leftLabel(s, d).replaceFirst('あと', ''), urgent: d.endAt - s.now < 30 * 60000) else Pill(statusLabel(d), color: statusColor(d)),
            ]),
          ]),
        ),
      ]),
    );
  }
}

/// 手順の表示（番号付き）
class _Steps extends StatelessWidget {
  const _Steps({required this.labels, required this.index});
  final List<String> labels;
  final int index;
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      for (var i = 0; i < labels.length; i++) ...[
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(color: i < index ? kGreen : (i == index ? kRed : softColor(context)), shape: BoxShape.circle),
          alignment: Alignment.center,
          child: i < index
              ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
              : Text('${i + 1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: i == index ? Colors.white : mutedColor(context))),
        ),
        const SizedBox(width: 5),
        Text(labels[i], style: TextStyle(fontSize: 12.5, fontWeight: i == index ? FontWeight.w900 : FontWeight.w700, color: i <= index ? null : mutedColor(context))),
        if (i < labels.length - 1) Expanded(child: Container(height: 2, margin: const EdgeInsets.symmetric(horizontal: 6), color: i < index ? kGreen : lineColor(context))),
      ],
    ]);
  }
}

/// 見切り品の登録（商品 → 値引き → 配信 → 確認）
class RegisterMikiriPage extends StatefulWidget {
  const RegisterMikiriPage({super.key, required this.c, this.initial});
  final AppController c;
  final Product? initial;
  @override
  State<RegisterMikiriPage> createState() => _RegisterMikiriPageState();
}

class _RegisterMikiriPageState extends State<RegisterMikiriPage> {
  int step = 0;
  Product? p;
  int percent = 30;
  int yenOff = 0;
  int qty = 3;
  String end = 'close';
  bool photo = false;
  late int radius;
  bool toNear = true;
  bool toFav = true;
  bool wave = true;
  bool auto = true;
  final msg = TextEditingController();
  bool msgEdited = false;
  String q = '';

  @override
  void initState() {
    super.initState();
    p = widget.initial;
    if (p != null) step = 1;
    radius = widget.c.s.rules.defaultRadius;
  }

  int get price => p?.price ?? 0;
  int get sale => yenOff > 0 ? (price - yenOff).clamp(1, price).toInt() : salePrice(price, percent);
  int get pct => price == 0 ? 0 : ((price - sale) * 100 / price).round();

  int endAt() {
    final s = widget.c.s;
    final close = closeAt(s, storeById(s, s.staffStore));
    if (end == 'close') return close;
    final v = s.now + int.parse(end) * 60000;
    return v > close ? close : v;
  }

  /// 自動値下げの時刻（終了1時間前。すでに1時間を切っていれば終了30分前、それも過ぎていれば無し）
  int autoAt() {
    if (!auto) return 0;
    final e = endAt();
    final now = widget.c.s.now;
    if (e - 60 * 60000 > now + 5 * 60000) return e - 60 * 60000;
    if (e - 30 * 60000 > now + 5 * 60000) return e - 30 * 60000;
    return 0;
  }

  Deal draft() {
    final d = widget.c.draft(
      kind: 'mikiri',
      title: p!.name,
      cat: p!.cat,
      jan: p!.jan,
      price: price,
      sale: sale,
      percent: pct,
      qty: qty,
      startAt: widget.c.s.now,
      endAt: endAt(),
      radius: radius,
      toNear: toNear,
      toFav: toFav,
      photo: photo,
      wave: wave,
      autoAt: autoAt(),
      autoPercent: pct >= 50 ? (pct + 20 > 70 ? 70 : pct + 20) : 50,
    );
    if (msgEdited) d.message = msg.text;
    return d;
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final s = c.s;
        final st = storeById(s, s.staffStore);
        final closed = !storeOpen(s, st);
        Widget body;
        switch (step) {
          case 0:
            body = _product(context);
            break;
          case 1:
            body = _discount(context);
            break;
          case 2:
            body = _delivery(context);
            break;
          default:
            body = _confirm(context);
        }
        return Scaffold(
          appBar: AppBar(title: const Text('見切り品を登録')),
          body: Column(children: [
            Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8), child: _Steps(labels: const ['商品', '値引き', '配信', '確認'], index: step)),
            if (closed)
              Container(
                width: double.infinity,
                color: kOrange.withValues(alpha: .15),
                padding: const EdgeInsets.all(10),
                child: Text('営業時間外です（${minLabel(st.openMin)}〜${minLabel(st.closeMin)}）。操作パネルで時刻を戻すか、初期化してください', style: const TextStyle(fontSize: 12.5, color: kOrange, fontWeight: FontWeight.w700)),
              ),
            Expanded(child: body),
          ]),
          bottomNavigationBar: step == 0
              ? null
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Row(children: [
                      OutlinedButton(onPressed: () => setState(() => step--), child: const Text('戻る')),
                      const SizedBox(width: 10),
                      Expanded(
                        child: step < 3
                            ? FilledButton(
                                onPressed: step == 1 && pct < c.s.rules.minPercent
                                    ? null
                                    : () => setState(() {
                                  step++;
                                  if (step == 2 && !msgEdited) msg.text = draft().message;
                                }),
                                child: const Text('次へ'))
                            : FilledButton.icon(
                                style: FilledButton.styleFrom(backgroundColor: kRed),
                                onPressed: closed
                                    ? null
                                    : () {
                                        final d = c.register(draft());
                                        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => DeliveringPage(c: c, id: d.id)));
                                      },
                                icon: const Icon(Icons.send),
                                label: const Text('登録して配信'),
                              ),
                      ),
                    ]),
                  ),
                ),
        );
      },
    );
  }

  Widget _product(BuildContext context) {
    final list = kProducts.where((x) => q.isEmpty || x.name.contains(q) || x.jan.contains(q) || x.cat.contains(q)).toList();
    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
      FilledButton.icon(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64), backgroundColor: kInk),
        onPressed: () async {
          final r = await Navigator.of(context).push<Product>(MaterialPageRoute(builder: (_) => const ScanPage()));
          if (r != null) {
            setState(() {
              p = r;
              step = 1;
            });
          }
        },
        icon: const Icon(Icons.qr_code_scanner, size: 28),
        label: const Text('バーコードを読み取る', style: TextStyle(fontSize: 17)),
      ),
      const SizedBox(height: 16),
      TextField(
        decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: '商品名・JANコードで検索'),
        onChanged: (v) => setState(() => q = v.trim()),
      ),
      const SizedBox(height: 8),
      for (final x in list)
        Card(
          child: ListTile(
            leading: CatThumb(cat: x.cat, size: 42),
            title: Text(x.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${x.cat}・JAN ${x.jan}'),
            trailing: Text(yen(x.price), style: const TextStyle(fontWeight: FontWeight.w800)),
            onTap: () => setState(() {
              p = x;
              step = 1;
            }),
          ),
        ),
      if (list.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('該当する商品がありません', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey))),
    ]);
  }

  Widget _discount(BuildContext context) {
    final s = widget.c.s;
    final st = storeById(s, s.staffStore);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
      Panel(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          CatThumb(cat: p!.cat, photo: photo, size: 56, radius: 14),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p!.name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
              Text('通常 ${yen(price)}・JAN ${p!.jan}', style: TextStyle(fontSize: 12, color: mutedColor(context))),
            ]),
          ),
          TextButton(onPressed: () => setState(() => step = 0), child: const Text('変更')),
        ]),
      ),
      const SectionTitle('値引きシールを選ぶ'),
      GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        children: [
          for (final v in [10, 20, 30, 40, 50])
            Opacity(
              opacity: v < s.rules.minPercent ? .3 : 1,
              child: _StickerChoice(
                on: yenOff == 0 && percent == v,
                onTap: () => setState(() {
                  if (v < s.rules.minPercent) return;
                  percent = v;
                  yenOff = 0;
                }),
                child: Sticker(percent: v, size: 54, angle: 0),
              ),
            ),
          for (final v in [50, 100])
            _StickerChoice(
              on: yenOff == v,
              onTap: () => setState(() => yenOff = v),
              child: Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(color: kTag, shape: BoxShape.circle, border: Border.all(color: kRed, width: 2.4)),
                alignment: Alignment.center,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('$v円', style: const TextStyle(color: kRed, fontWeight: FontWeight.w900, fontSize: 15, height: 1)),
                  const Text('引き', style: TextStyle(color: kRed, fontWeight: FontWeight.w900, fontSize: 9.5)),
                ]),
              ),
            ),
        ],
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        decoration: BoxDecoration(color: cardColor(context), borderRadius: BorderRadius.circular(18), boxShadow: softShadow(context)),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('通常 ${yen(price)}', style: TextStyle(decoration: TextDecoration.lineThrough, color: mutedColor(context), fontWeight: FontWeight.w700)),
              Text.rich(TextSpan(children: [
                TextSpan(text: yen(sale).replaceAll('円', ''), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: kRed, height: 1.1)),
                const TextSpan(text: '円', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: kRed)),
              ])),
            ]),
          ),
          Sticker(percent: pct, size: 64),
        ]),
      ),
      if (pct < s.rules.minPercent)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text('本部ルール：値引き率は${s.rules.minPercent}%以上にしてください（現在${pct}%）。「割引が小さすぎる」という利用者の不満を防ぐためのルールです。',
              style: const TextStyle(color: kRed, fontWeight: FontWeight.w800, fontSize: 12.5, height: 1.5)),
        ),
      if (p!.allergens.isNotEmpty || p!.life.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text('アプリに表示：${p!.life.isEmpty ? '' : '期限 ${p!.life}　'}${p!.allergens.isEmpty ? '' : '特定原材料 ${p!.allergens.join('・')}'}（商品マスタから自動）',
              style: TextStyle(fontSize: 12, color: mutedColor(context))),
        ),
      const SectionTitle('数量'),
      Row(children: [
        IconButton.filledTonal(onPressed: qty > 1 ? () => setState(() => qty--) : null, icon: const Icon(Icons.remove)),
        Expanded(child: Text('$qty点', textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900))),
        IconButton.filledTonal(onPressed: qty < 50 ? () => setState(() => qty++) : null, icon: const Icon(Icons.add)),
      ]),
      const SectionTitle('掲載の終了'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final e in const [('close', '閉店まで'), ('30', '30分後'), ('60', '1時間後'), ('120', '2時間後')])
          ChoiceChip(label: Text(e.$2), selected: end == e.$1, onSelected: (_) => setState(() => end = e.$1)),
      ]),
      const SizedBox(height: 6),
      Text('${hm(endAt())}に自動で掲載を終了します（閉店 ${minLabel(st.closeMin)}）', style: const TextStyle(fontSize: 12, color: Colors.grey)),
      const SizedBox(height: 6),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: auto,
        onChanged: (v) => setState(() => auto = v),
        title: const Text('自動で段階値下げ'),
        subtitle: Text(autoAt() == 0
            ? (auto ? '終了まで時間が短いため、自動値下げは行いません' : '売れ残りそうなときも手動で値下げします')
            : '${hm(autoAt())}に売れ残っていれば ${pct >= 50 ? (pct + 20 > 70 ? 70 : pct + 20) : 50}%引きにして自動で再配信'),
      ),
      const SectionTitle('売場の写真（任意）'),
      Row(children: [
        CatThumb(cat: p!.cat, photo: photo, size: 64),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () async {
              final r = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => PhotoPage(cat: p!.cat)));
              if (r == true) setState(() => photo = true);
            },
            icon: const Icon(Icons.photo_camera),
            label: Text(photo ? '撮り直す' : '写真を撮る'),
          ),
        ),
        if (photo) IconButton(onPressed: () => setState(() => photo = false), icon: const Icon(Icons.delete_outline)),
      ]),
      const SizedBox(height: 16),
      OutlinedButton.icon(
        onPressed: () => showLabel(context, widget.c, p!.name, price, sale, pct, qty),
        icon: const Icon(Icons.print),
        label: const Text('値引きシールを印刷'),
      ),
    ]);
  }

  Widget _delivery(BuildContext context) {
    final s = widget.c.s;
    final d = draft();
    final e = extract(s, d);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
      TownMap(s: s, focusStore: s.staffStore, radius: radius, showMembers: true, targets: e.targets, showMe: true),
      const SizedBox(height: 6),
      const Text('オレンジの点が配信対象の会員（青は「お客さまアプリ」の現在地）', style: TextStyle(fontSize: 11.5, color: Colors.grey)),
      SectionTitle('配信範囲', trailing: Text(distLabel(radius.toDouble()), style: const TextStyle(fontWeight: FontWeight.w900))),
      Slider(
        value: radius.toDouble(),
        min: 300,
        max: 2000,
        divisions: 17,
        label: distLabel(radius.toDouble()),
        onChanged: (v) => setState(() => radius = v.round()),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: toNear,
        onChanged: (v) => setState(() => toNear = v),
        title: const Text('近くにいる会員'),
        subtitle: Text('範囲内にいて位置情報が${s.rules.locTtl}分以内に更新された会員'),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: toFav,
        onChanged: (v) => setState(() => toFav = v),
        title: const Text('この店舗をお気に入りにしている会員'),
        subtitle: const Text('距離に関係なく配信'),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: wave,
        onChanged: (v) => setState(() => wave = v),
        title: const Text('段階配信（おすすめ）'),
        subtitle: Text('残り$qty点に見合う${qty * 2 < 3 ? 3 : qty * 2}人へ近い順に配信。売れ残れば$kWaveMin分ごとに範囲を広げて追加配信し、完売したら残りの人には送りません'),
      ),
      SectionTitle('配信対象（見込み）', trailing: Text('${e.blocked.isEmpty ? e.targets.length : 0}人', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: kRed))),
      FunnelView(rows: FunnelView.fromExtraction(e), blocked: e.blocked),
      if (e.stale > 0) Text('※範囲内でも位置情報が古い会員 ${e.stale}人は除外しています', style: const TextStyle(fontSize: 12, color: Colors.grey)),
      Text('内訳：近くにいる会員 ${e.near}人／帰り道の会員 ${e.route}人／お気に入り登録者 ${e.fav}人${wave && e.targets.length > (qty * 2 < 3 ? 3 : qty * 2) ? '\n段階配信：まず近い${qty * 2 < 3 ? 3 : qty * 2}人に配信し、残り${e.targets.length - (qty * 2 < 3 ? 3 : qty * 2)}人は売れ残ったときだけ順に配信' : ''}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
      const SectionTitle('通知の文面'),
      TextField(
        controller: msg,
        maxLines: 3,
        onChanged: (_) => setState(() => msgEdited = true),
      ),
      if (msgEdited)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
              onPressed: () => setState(() {
                    msgEdited = false;
                    msg.text = draft().message;
                  }),
              child: const Text('自動作成に戻す')),
        ),
    ]);
  }

  Widget _confirm(BuildContext context) {
    final s = widget.c.s;
    final d = draft();
    final e = extract(s, d);
    final st = storeById(s, d.storeId);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
      const SectionTitle('お客さまに届く通知'),
      PushPreview(title: '値下げのお知らせ｜${st.name}', body: d.message),
      const SectionTitle('登録内容'),
      Card(
        child: Column(children: [
          _kv('商品', d.title),
          _kv('価格', '${yen(d.price)} → ${yen(d.sale)}（${d.percent}%引き）'),
          _kv('数量', '${d.qty}点'),
          _kv('掲載', '${hm(s.now)}〜${hm(d.endAt)}'),
          _kv('写真', d.photo ? 'あり' : 'なし'),
          _kv('配信範囲', '${distLabel(d.radius.toDouble())}${d.toNear ? '・近くの会員' : ''}${d.toFav ? '・お気に入り登録者' : ''}'),
          _kv('配信対象', e.blocked.isEmpty ? (d.wave && e.targets.length > waveSize(d) ? '${e.targets.length}人（まず近い${waveSize(d)}人に即時、残りは段階配信）' : '${e.targets.length}人（即時）') : '配信なし（アプリ掲載のみ）'),
          _kv('自動値下げ', d.autoAt == 0 ? 'なし' : '${hm(d.autoAt)}に売れ残っていれば${d.autoPercent}%引き'),
        ]),
      ),
      if (e.blocked.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: FunnelView(rows: const [], blocked: e.blocked)),
    ]);
  }
}

Widget _kv(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 80, child: Text(k, style: const TextStyle(color: Colors.grey, fontSize: 13))),
        Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w700))),
      ]),
    );

/// 通知のプレビュー（スマホのロック画面の通知の見た目）
class PushPreview extends StatelessWidget {
  const PushPreview({super.key, required this.title, required this.body});
  final String title;
  final String body;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF2A2F2D) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .12), blurRadius: 16, offset: const Offset(0, 4))],
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const AppLogo(size: 36),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Text(kAppName, style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w700)),
              Spacer(),
              Text('今', style: TextStyle(fontSize: 12, color: Colors.grey)),
            ]),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            Text(body, style: const TextStyle(fontSize: 13)),
          ]),
        ),
      ]),
    );
  }
}

/// 値引きシールの印刷（プリンタには送信しない）
void showLabel(BuildContext context, AppController c, String name, int price, int sale, int pct, int qty) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('値引きシール'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 220,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: kTag, borderRadius: BorderRadius.circular(10), border: Border.all(color: kRed, width: 3)),
          child: Column(children: [
            Text(pct >= 50 ? '半額' : '$pct%引', style: const TextStyle(color: kRed, fontSize: 34, fontWeight: FontWeight.w900, height: 1)),
            const SizedBox(height: 4),
            Text(name, style: const TextStyle(color: Colors.black, fontSize: 12, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
            Text('${yen(price)} → ${yen(sale)}', style: const TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.w900)),
            Text('${dateLabel(c.s.now)} ${hm(c.s.now)}  $kBrand', style: const TextStyle(color: Colors.black54, fontSize: 10)),
          ]),
        ),
        const SizedBox(height: 10),
        Text('$qty枚印刷します', style: const TextStyle(color: Colors.grey)),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('キャンセル')),
        FilledButton(
          onPressed: () {
            Navigator.pop(context);
            c.say('値引きシールを$qty枚印刷しました（ラベルプリンタ PR-01）');
          },
          child: const Text('印刷する'),
        ),
      ],
    ),
  );
}

/// バーコード読み取り（カメラの代わりに、棚の商品をタップして「かざす」）
class ScanPage extends StatefulWidget {
  const ScanPage({super.key});
  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
  Product? reading;
  bool hit = false;

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  Future<void> _read(Product p) async {
    if (reading != null) return;
    setState(() => reading = p);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    setState(() => hit = true);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (mounted) Navigator.of(context).pop(p);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, title: const Text('バーコードを読み取る', style: TextStyle(color: Colors.white))),
      body: Column(children: [
        Expanded(
          child: Stack(alignment: Alignment.center, children: [
            Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(colors: [Color(0xFF3A4440), Color(0xFF0E1110)], radius: 1),
              ),
            ),
            if (reading != null)
              AnimatedScale(
                scale: hit ? 1.05 : 1,
                duration: const Duration(milliseconds: 200),
                child: Container(
                  width: 220,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(reading!.name, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    FakeBarcode(code: reading!.jan, height: 50),
                    Text(reading!.jan, style: const TextStyle(color: Colors.black, letterSpacing: 2, fontSize: 12)),
                  ]),
                ),
              ),
            SizedBox(
              width: 260,
              height: 170,
              child: Stack(children: [
                Container(decoration: BoxDecoration(border: Border.all(color: hit ? kGreen : Colors.white, width: 3), borderRadius: BorderRadius.circular(16))),
                if (!hit)
                  AnimatedBuilder(
                    animation: a,
                    builder: (context, _) => Positioned(
                      top: 10 + a.value * 150,
                      left: 12,
                      right: 12,
                      child: Container(height: 2, color: kRed),
                    ),
                  ),
              ]),
            ),
            Positioned(
              bottom: 20,
              child: Text(hit ? '読み取りました' : (reading == null ? '枠の中にバーコードを合わせてください' : '読み取り中…'),
                  style: TextStyle(color: hit ? kGreen : Colors.white, fontWeight: FontWeight.w800)),
            ),
          ]),
        ),
        Container(
          color: const Color(0xFF151918),
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('モック：売場の商品をタップすると、カメラにかざしたことになります', style: TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 8),
            SizedBox(
              height: 92,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final p in kProducts)
                  GestureDetector(
                    onTap: () => _read(p),
                    child: Container(
                      width: 92,
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(color: const Color(0xFF232826), borderRadius: BorderRadius.circular(12)),
                      child: Column(children: [
                        CatThumb(cat: p.cat, size: 40),
                        const SizedBox(height: 4),
                        Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 10.5)),
                      ]),
                    ),
                  ),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// 売場の写真の撮影（カメラの代わりの画面）
class PhotoPage extends StatefulWidget {
  const PhotoPage({super.key, required this.cat});
  final String cat;
  @override
  State<PhotoPage> createState() => _PhotoPageState();
}

class _PhotoPageState extends State<PhotoPage> {
  bool flash = false;
  bool taken = false;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, title: const Text('売場の写真', style: TextStyle(color: Colors.white))),
      body: Stack(children: [
        Column(children: [
          Expanded(child: Center(child: CatThumb(cat: widget.cat, photo: true, size: 260))),
          Padding(
            padding: const EdgeInsets.all(24),
            child: taken
                ? Row(children: [
                    Expanded(child: OutlinedButton(style: OutlinedButton.styleFrom(foregroundColor: Colors.white), onPressed: () => setState(() => taken = false), child: const Text('撮り直す'))),
                    const SizedBox(width: 12),
                    Expanded(child: FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('この写真を使う'))),
                  ])
                : GestureDetector(
                    onTap: () async {
                      setState(() => flash = true);
                      await Future<void>.delayed(const Duration(milliseconds: 160));
                      if (mounted) {
                        setState(() {
                          flash = false;
                          taken = true;
                        });
                      }
                    },
                    child: Container(
                      width: 74,
                      height: 74,
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 5)),
                      child: const Padding(padding: EdgeInsets.all(4), child: CircleAvatar(backgroundColor: Colors.white)),
                    ),
                  ),
          ),
        ]),
        IgnorePointer(child: AnimatedOpacity(opacity: flash ? 1 : 0, duration: const Duration(milliseconds: 120), child: Container(color: Colors.white))),
      ]),
    );
  }
}

/// 登録後の「抽出 → 配信」の進み具合
class DeliveringPage extends StatefulWidget {
  const DeliveringPage({super.key, required this.c, required this.id});
  final AppController c;
  final String id;
  @override
  State<DeliveringPage> createState() => _DeliveringPageState();
}

class _DeliveringPageState extends State<DeliveringPage> {
  int phase = 0;
  int count = 0;
  Timer? t;

  @override
  void initState() {
    super.initState();
    final d = dealById(widget.c.s, widget.id)!;
    final target = d.funnels.isEmpty ? 0 : d.funnels.last.sent;
    final scheduled = d.status == 'scheduled';
    var ticks = 0;
    t = Timer.periodic(const Duration(milliseconds: 60), (timer) {
      ticks++;
      setState(() {
        if (scheduled) {
          phase = 3;
          timer.cancel();
          return;
        }
        if (ticks < 14) {
          phase = 0;
        } else if (ticks < 28) {
          phase = 1;
        } else if (count < target) {
          phase = 2;
          count = (count + (target / 12).ceil()).clamp(0, target).toInt();
        } else {
          phase = 3;
          timer.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final d = dealById(c.s, widget.id)!;
    final f = d.funnels.isEmpty ? null : d.funnels.last;
    final scheduled = d.status == 'scheduled';
    final steps = ['会員の現在地とジオフェンスを照合', '興味カテゴリ・受け取り時間帯・上限で絞り込み', 'プッシュ通知を配信'];
    return Scaffold(
      appBar: AppBar(title: Text(scheduled ? '予約しました' : '配信'), automaticallyImplyLeading: false),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        if (!scheduled)
          for (var i = 0; i < steps.length; i++)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: phase > i
                  ? const Icon(Icons.check_circle, color: kGreen)
                  : (phase == i ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3)) : const Icon(Icons.circle_outlined, color: Colors.grey)),
              title: Text(i == 2 && phase >= 2 ? '${steps[i]}（$count人）' : steps[i], style: TextStyle(fontWeight: phase == i ? FontWeight.w800 : FontWeight.w500)),
            ),
        if (phase == 3) ...[
          const SizedBox(height: 10),
          Center(
            child: Column(children: [
              Icon(scheduled ? Icons.event_available : (f != null && f.blocked.isEmpty ? Icons.send : Icons.storefront), size: 54, color: kGreen),
              const SizedBox(height: 8),
              Text(
                scheduled ? '${hm(d.startAt)}に自動で配信します' : (f != null && f.blocked.isEmpty ? '${f.sent}人に配信しました' : 'アプリに掲載しました'),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 4),
              Text(dealHeadline(d), style: const TextStyle(color: Colors.grey)),
            ]),
          ),
          const SizedBox(height: 16),
          if (f != null) FunnelView(rows: FunnelView.fromFunnel(f), blocked: f.blocked),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => StaffDealPage(c: c, id: d.id))),
            child: const Text('反応を見る'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => RegisterMikiriPage(c: c))),
            child: const Text('続けて見切り品を登録'),
          ),
          TextButton(onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst), child: const Text('ホームへ')),
        ],
      ]),
    );
  }
}

/// タイムセールの登録（カテゴリ全品・開始時刻の予約）
class RegisterTimesalePage extends StatefulWidget {
  const RegisterTimesalePage({super.key, required this.c});
  final AppController c;
  @override
  State<RegisterTimesalePage> createState() => _RegisterTimesalePageState();
}

class _RegisterTimesalePageState extends State<RegisterTimesalePage> {
  final title = TextEditingController(text: '惣菜・弁当 全品20%引き');
  String cat = '惣菜・弁当';
  int percent = 20;
  int startIn = 0;
  int duration = 60;
  late int radius = widget.c.s.rules.defaultRadius;
  bool toNear = true;
  bool toFav = true;

  Deal draft() {
    final s = widget.c.s;
    final st = storeById(s, s.staffStore);
    final close = closeAt(s, st);
    final start = s.now + startIn * 60000;
    final end = start + duration * 60000 > close ? close : start + duration * 60000;
    return widget.c.draft(
      kind: 'timesale',
      title: title.text.trim().isEmpty ? '$cat タイムセール' : title.text.trim(),
      cat: cat,
      jan: '',
      price: 0,
      sale: 0,
      percent: percent,
      qty: 0,
      startAt: start,
      endAt: end,
      radius: radius,
      toNear: toNear,
      toFav: toFav,
    );
  }

  void _template(String c, int p) {
    setState(() {
      cat = c;
      percent = p;
      title.text = '$c 全品$p%引き';
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final s = c.s;
        final d = draft();
        final e = extract(s, d);
        final st = storeById(s, s.staffStore);
        final ok = storeOpen(s, st) && d.endAt > d.startAt;
        return Scaffold(
          appBar: AppBar(title: const Text('タイムセールを登録')),
          body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
            const SectionTitle('よく使うセール'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ActionChip(label: const Text('惣菜・弁当 20%'), onPressed: () => _template('惣菜・弁当', 20)),
              ActionChip(label: const Text('パン・日配 30%'), onPressed: () => _template('パン・日配', 30)),
              ActionChip(label: const Text('生鮮 半額'), onPressed: () => _template('生鮮', 50)),
              ActionChip(label: const Text('日用品 10%'), onPressed: () => _template('医薬品・日用品', 10)),
            ]),
            const SizedBox(height: 14),
            TextField(controller: title, decoration: const InputDecoration(labelText: 'セール名'), onChanged: (_) => setState(() {})),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: cat,
              items: [for (final x in kCats) DropdownMenuItem(value: x, child: Text(x))],
              onChanged: (v) => setState(() => cat = v ?? cat),
              decoration: const InputDecoration(labelText: '対象カテゴリ（会員の興味カテゴリと照合）'),
            ),
            const SectionTitle('値引き'),
            Wrap(spacing: 8, children: [
              for (final v in [10, 20, 30, 50].where((v) => v >= c.s.rules.minPercent)) ChoiceChip(label: Text(v == 50 ? '半額' : '$v%引き'), selected: percent == v, onSelected: (_) => setState(() => percent = v)),
            ]),
            const SectionTitle('開始'),
            Wrap(spacing: 8, children: [
              for (final v in const [(0, '今すぐ'), (15, '15分後'), (30, '30分後'), (60, '1時間後')])
                ChoiceChip(label: Text(v.$2), selected: startIn == v.$1, onSelected: (_) => setState(() => startIn = v.$1)),
            ]),
            const SectionTitle('時間'),
            Wrap(spacing: 8, children: [
              for (final v in [30, 60, 90, 120]) ChoiceChip(label: Text('$v分'), selected: duration == v, onSelected: (_) => setState(() => duration = v)),
            ]),
            const SizedBox(height: 6),
            Text('${hm(d.startAt)}〜${hm(d.endAt)}${startIn > 0 ? '（開始時刻に自動で配信）' : '（登録と同時に配信）'}', style: const TextStyle(fontWeight: FontWeight.w800)),
            SectionTitle('配信範囲', trailing: Text(distLabel(radius.toDouble()), style: const TextStyle(fontWeight: FontWeight.w900))),
            Slider(value: radius.toDouble(), min: 300, max: 2000, divisions: 17, onChanged: (v) => setState(() => radius = v.round())),
            Row(children: [
              Expanded(child: CheckboxListTile(contentPadding: EdgeInsets.zero, value: toNear, onChanged: (v) => setState(() => toNear = v ?? true), title: const Text('近くの会員'))),
              Expanded(child: CheckboxListTile(contentPadding: EdgeInsets.zero, value: toFav, onChanged: (v) => setState(() => toFav = v ?? true), title: const Text('お気に入り'))),
            ]),
            SectionTitle(startIn > 0 ? '配信対象（いまの見込み）' : '配信対象', trailing: Text('${e.blocked.isEmpty ? e.targets.length : 0}人', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: kRed))),
            FunnelView(rows: FunnelView.fromExtraction(e), blocked: e.blocked),
            const SectionTitle('お客さまに届く通知'),
            PushPreview(title: 'タイムセール開始｜${st.name}', body: d.message),
            const SizedBox(height: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: kBlue),
              onPressed: ok
                  ? () {
                      final r = c.register(draft());
                      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => DeliveringPage(c: c, id: r.id)));
                    }
                  : null,
              icon: Icon(startIn > 0 ? Icons.event : Icons.send),
              label: Text(startIn > 0 ? '予約する' : '登録して配信'),
            ),
            if (!ok) const Padding(padding: EdgeInsets.only(top: 8), child: Text('営業時間外のため登録できません', textAlign: TextAlign.center, style: TextStyle(color: kRed))),
          ]),
        );
      },
    );
  }
}

/// 登録した値下げの詳細（反応・販売の記録・変更）
class StaffDealPage extends StatelessWidget {
  const StaffDealPage({super.key, required this.c, required this.id});
  final AppController c;
  final String id;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final s = c.s;
        final d = dealById(s, id);
        if (d == null) return const Scaffold(body: Center(child: Text('見つかりません')));
        final live = d.status == 'active';
        return Scaffold(
          appBar: AppBar(title: Text(d.isMikiri ? '見切り品' : 'タイムセール')),
          body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
            Row(children: [
              CatThumb(cat: d.cat, photo: d.photo, size: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(dealHeadline(d), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 2),
                  PriceLine(d: d),
                ]),
              ),
              Pill(statusLabel(d), color: statusColor(d)),
            ]),
            const SizedBox(height: 8),
            Text(
              d.status == 'scheduled'
                  ? '${hm(d.startAt)}開始・${hm(d.endAt)}終了（開始時に自動配信）'
                  : '${hm(d.startAt)}〜${hm(d.endAt)}・${live ? leftLabel(s, d) : statusLabel(d)}・登録 ${kStaff[d.staff] ?? d.staff}',
              style: const TextStyle(fontSize: 12.5, color: Colors.grey),
            ),
            if (d.isMikiri) ...[
              const SizedBox(height: 12),
              Row(children: [
                Text('残り ${d.left} / ${d.qty}点', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                const Spacer(),
                Text('販売 ${d.sold}点・回収 ${yen(d.sold * d.sale)}', style: const TextStyle(fontSize: 12.5)),
              ]),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(value: d.qty == 0 ? 0 : d.sold / d.qty, minHeight: 10, color: kGreen, backgroundColor: kGreen.withValues(alpha: .15)),
              ),
            ],
            const SectionTitle('お客さまの反応（リアルタイム）'),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: .95,
              children: [
                Metric('配信', '${d.sentTo.length}人'),
                Metric('開封', '${d.opened}人', sub: d.sentTo.isEmpty ? '-' : '${(d.opened * 100 / d.sentTo.length).round()}%'),
                Metric('来店', '${d.visited}人', sub: d.sentTo.isEmpty ? '-' : '${(d.visited * 100 / d.sentTo.length).round()}%'),
                Metric('購入', '${d.bought}人', color: kGreen),
              ],
            ),
            const SizedBox(height: 10),
            TownMap(
              s: s,
              focusStore: d.storeId,
              radius: d.radius,
              showMembers: true,
              memberColor: (m) {
                Reaction? r;
                for (final x in d.reactions) {
                  if (x.memberId == m.id) r = x;
                }
                if (r != null && r.visited) return kRed;
                if (r != null && r.opened) return kOrange;
                if (d.sentTo.contains(m.id)) return kBlue;
                return Colors.grey.withValues(alpha: .4);
              },
            ),
            const SizedBox(height: 4),
            const Wrap(spacing: 10, children: [
              _Legend(kBlue, '配信'),
              _Legend(kOrange, '開封'),
              _Legend(kRed, '来店'),
            ]),
            if (d.isMikiri) _SmartPanel(c: c, d: d),
            if (live || d.status == 'soldout' || d.status == 'scheduled') ...[
              const SectionTitle('操作'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (live)
                  FilledButton.icon(
                    onPressed: () => _saleSheet(context, d),
                    icon: const Icon(Icons.point_of_sale),
                    label: const Text('販売を記録'),
                  ),
                if (live && d.isMikiri && d.percent < 70)
                  OutlinedButton.icon(onPressed: () => _remarkSheet(context, d), icon: const Icon(Icons.trending_down), label: const Text('さらに値下げ')),
                if (d.isMikiri && d.status != 'scheduled')
                  OutlinedButton.icon(onPressed: () => c.addQty(d, 1), icon: const Icon(Icons.add), label: const Text('数量+1')),
                if (live) OutlinedButton.icon(onPressed: () => c.extend(d, 30), icon: const Icon(Icons.more_time), label: const Text('30分延長')),
                if (d.isMikiri) OutlinedButton.icon(onPressed: () => showLabel(context, c, d.title, d.price, d.sale, d.percent, d.left), icon: const Icon(Icons.print), label: const Text('シール再印刷')),
                if (live) OutlinedButton.icon(onPressed: () => c.endDeal(d), icon: const Icon(Icons.stop_circle_outlined), label: const Text('掲載を終了')),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: kRed),
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('取り消しますか？'),
                        content: const Text('アプリから非表示になります。配信済みの通知は取り消せません。'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('やめる')),
                          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('取り消す')),
                        ],
                      ),
                    );
                    if (ok == true) c.cancelDeal(d);
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('取消'),
                ),
              ]),
            ],
            const SectionTitle('配信の記録（抽出の内訳）'),
            if (d.funnels.isEmpty) const Text('まだ配信していません', style: TextStyle(color: Colors.grey)),
            for (final f in d.funnels.reversed)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${hm(f.at)}  ${f.label}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    FunnelView(rows: FunnelView.fromFunnel(f), blocked: f.blocked),
                    Text('近く${f.near}人・帰り道${f.route}人・お気に入り${f.fav}人・位置が古く除外${f.stale}人', style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
                  ]),
                ),
              ),
          ]),
        );
      },
    );
  }

  void _saleSheet(BuildContext context, Deal d) {
    var qty = 1;
    var withMember = false;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, set) {
          final s = c.s;
          final near = distTo(me(s), storeById(s, d.storeId)) <= kStoreDoor;
          final maxQ = d.isMikiri ? d.left : 20;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('販売を記録', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                Text(dealHeadline(d), style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 14),
                Row(children: [
                  IconButton.filledTonal(onPressed: qty > 1 ? () => set(() => qty--) : null, icon: const Icon(Icons.remove)),
                  Expanded(child: Text('$qty点', textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900))),
                  IconButton.filledTonal(onPressed: qty < maxQ ? () => set(() => qty++) : null, icon: const Icon(Icons.add)),
                ]),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: withMember && near,
                  onChanged: near ? (v) => set(() => withMember = v) : null,
                  title: const Text('会員証を読み取った'),
                  subtitle: Text(near ? 'デモ 花子（0000-0001-2345）がレジにいます' : 'お客さまアプリの会員が店内にいません（お客さまアプリの道順で「お店に着いた」にすると読み取れます）'),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () {
                    c.recordSale(d, qty, withMember: withMember && near);
                    Navigator.pop(context);
                  },
                  child: const Text('記録する'),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }

  void _remarkSheet(BuildContext context, Deal d) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('さらに値下げ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            Text('現在 ${d.percent}%引き（${yen(d.sale)}）。変更すると、条件に合う会員（配信済みの会員を含む）へ「さらに値下げ」を再配信します。', style: const TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 12),
            for (final v in [40, 50, 60, 70].where((v) => v > d.percent))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton(
                  onPressed: () {
                    c.remarkdown(d, v);
                    Navigator.pop(context);
                  },
                  child: Text('${v == 50 ? '半額' : '$v%引き'}（${yen(salePrice(d.price, v))}）にする'),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.text);
  final Color color;
  final String text;
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 4),
      Text(text, style: const TextStyle(fontSize: 11.5)),
    ]);
  }
}


/// 差別化機能の状況（段階配信・キープ・売れ残り予測・自動値下げ・無駄足防止）
class _SmartPanel extends StatelessWidget {
  const _SmartPanel({required this.c, required this.d});
  final AppController c;
  final Deal d;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final proj = projectedLeft(s, d);
    Widget row(IconData i, Color col, String title, String sub, [Widget? trailing]) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(i, color: col, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                Text(sub, style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ]),
            ),
            if (trailing != null) trailing,
          ]),
        );
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
          child: Column(children: [
            if (d.live && proj > 0)
              row(Icons.insights, kOrange, '売れ残り予測：終了時に約$proj点', '販売ペースと来店予定から予測。さらに値下げすると回収しやすくなります',
                  d.percent < 70 ? TextButton(onPressed: () => c.remarkdown(d, d.percent >= 50 ? 70 : 50), child: Text(d.percent >= 50 ? '70%引きに' : '半額に')) : null)
            else if (d.live)
              row(Icons.insights, kGreen, '売れ残り予測：完売の見込み', '販売ペースと来店予定から予測'),
            if (d.wave)
              row(
                Icons.waves,
                kBlue,
                '段階配信：第${d.waveNo}波まで配信済み・待機${d.waveQueue.length}人',
                d.waveQueue.isEmpty
                    ? (d.notSent > 0 ? '完売・終了のため${d.notSent}人には送らずに済みました' : '待機中の会員はいません')
                    : '次の波は${hm(d.nextWaveAt)}（売れ残っていれば範囲を広げて配信）',
                d.live && d.waveQueue.isNotEmpty ? TextButton(onPressed: () => c.sendNextWave(d), child: const Text('今すぐ配信')) : null,
              ),
            row(Icons.lock_clock, kBlue, 'キープ（15分取り置き）：${d.keeps.length}点',
                d.keeps.isEmpty ? 'お客さまがアプリでキープすると、ここに表示されます' : d.keeps.map((k) => '${memberById(s, k.memberId).name}（${hm(k.until)}まで）').join('・')),
            if (d.autoAt > 0)
              row(Icons.schedule, kRed, '自動値下げ：${hm(d.autoAt)}に${d.autoPercent}%引き', d.autoDone ? '実施済み' : '売れ残っていれば自動で値下げし、再配信します'),
            row(Icons.directions_walk, kGreen, '無駄足の防止：${d.avoided}人', '完売時、向かっていたお客さまに完売を知らせて来店を取りやめてもらった人数'),
          ]),
        ),
      ),
    );
  }
}


class _StickerChoice extends StatelessWidget {
  const _StickerChoice({required this.on, required this.onTap, required this.child});
  final bool on;
  final VoidCallback onTap;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: on ? kRed.withValues(alpha: .08) : cardColor(context),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: on ? kRed : lineColor(context), width: on ? 2.5 : 1)),
          alignment: Alignment.center,
          child: AnimatedScale(scale: on ? 1.08 : .92, duration: const Duration(milliseconds: 180), child: child),
        ),
      ),
    );
  }
}

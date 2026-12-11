import 'package:flutter/material.dart';

import '../controller.dart';
import '../engine.dart';
import '../models.dart';
import '../seed.dart';
import 'common.dart';

/// お客さまアプリ（会員向けスマホアプリ）
class CustomerApp extends StatelessWidget {
  const CustomerApp({super.key, required this.c, required this.navKey});
  final AppController c;
  final GlobalKey<NavigatorState> navKey;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final a = c.s.me;
        if (!a.agreed) return _Welcome(c: c);
        if (!a.locAsked) return _AskLocation(c: c);
        if (!a.notifAsked) return _AskNotif(c: c);
        if (!a.setupDone) return _Setup(c: c);
        if (!a.loggedIn) return _Login(c: c);
        return Navigator(
          key: navKey,
          onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => CustomerHome(c: c)),
        );
      },
    );
  }
}

// ───────────── 初回起動 ─────────────

class _Welcome extends StatefulWidget {
  const _Welcome({required this.c});
  final AppController c;
  @override
  State<_Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<_Welcome> {
  bool ok = false;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(24, 40, 24, 24), children: [
          const Center(child: AppLogo(size: 84)),
          const SizedBox(height: 18),
          const Text('近くのお店の「値下げ」が、\nいちばんに届く。', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, height: 1.4)),
          const SizedBox(height: 10),
          const Text('$kBrandの見切り品・タイムセールを、お店の近くにいるときだけお知らせします。', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 24),
          const _Feature(Icons.near_me, 'お店の近くにいるときだけ', '通知が多すぎない。行ける距離のお得だけ'),
          const _Feature(Icons.timer, '終了時刻と残り数がわかる', '売り切れ前に、間に合うかすぐ判断'),
          const _Feature(Icons.tune, '好きなカテゴリだけ', 'お弁当だけ・日用品だけ、も選べます'),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('利用規約・プライバシーポリシー（要約）', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const Text('・位置情報は、近くのお店の値下げをお知らせするために使います\n・位置情報の履歴は保存せず、配信の判定にのみ使います\n・通知や位置情報は、設定からいつでもオフにできます',
                    style: TextStyle(fontSize: 13, height: 1.6)),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: ok,
                  onChanged: (v) => setState(() => ok = v ?? false),
                  title: const Text('同意する', style: TextStyle(fontWeight: FontWeight.w700)),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ]),
            ),
          ),
          FilledButton(onPressed: ok ? widget.c.agree : null, child: const Text('はじめる')),
        ]),
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature(this.icon, this.title, this.sub);
  final IconData icon;
  final String title;
  final String sub;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: kGreen.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: kGreen),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            Text(sub, style: const TextStyle(fontSize: 12.5, color: Colors.grey)),
          ]),
        ),
      ]),
    );
  }
}

class _Explain extends StatelessWidget {
  const _Explain({required this.icon, required this.title, required this.body, required this.button, required this.onPressed, required this.step});
  final IconData icon;
  final String title;
  final String body;
  final String button;
  final VoidCallback onPressed;
  final String step;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(step, style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w700)),
            const Spacer(),
            Center(
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(color: kGreen.withValues(alpha: .12), shape: BoxShape.circle),
                child: Icon(icon, size: 56, color: kGreen),
              ),
            ),
            const SizedBox(height: 24),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            Text(body, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, height: 1.6)),
            const Spacer(),
            FilledButton(onPressed: onPressed, child: Text(button)),
          ]),
        ),
      ),
    );
  }
}

class _AskLocation extends StatelessWidget {
  const _AskLocation({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    return _Explain(
      step: '1 / 3',
      icon: Icons.near_me,
      title: '位置情報をオンにしてください',
      body: 'お店の近くにいるときだけ、値下げをお知らせするために使います。\n位置の履歴は保存しません。',
      button: '次へ',
      onPressed: () async {
        final r = await osDialog(context,
            title: '“$kAppName”に位置情報の使用を許可しますか？',
            body: 'お店の近くにいるときに、値下げ情報をお知らせするために使用します。',
            yes: 'アプリの使用中は許可',
            no: '許可しない');
        c.answerLocation(r ?? false);
      },
    );
  }
}

class _AskNotif extends StatelessWidget {
  const _AskNotif({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    return _Explain(
      step: '2 / 3',
      icon: Icons.notifications_active,
      title: '通知をオンにしてください',
      body: '値下げは数が少なく、すぐ売り切れます。\n近くで始まったら、すぐにお知らせします。',
      button: '次へ',
      onPressed: () async {
        final r = await osDialog(context,
            title: '“$kAppName”は通知を送信します。よろしいですか？', body: '通知にはテキスト、サウンド、アイコンバッジが利用される可能性があります。', yes: '許可', no: '許可しない');
        c.answerNotif(r ?? false);
      },
    );
  }
}

class _Setup extends StatefulWidget {
  const _Setup({required this.c});
  final AppController c;
  @override
  State<_Setup> createState() => _SetupState();
}

class _SetupState extends State<_Setup> {
  late List<String> cats = [...widget.c.meM.cats];
  late int distance = widget.c.meM.distance;
  late List<String> fav = [...widget.c.meM.fav];

  @override
  Widget build(BuildContext context) {
    final s = widget.c.s;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(24), children: [
          const Text('3 / 3', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text('受け取る値下げを選ぶ', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const Text('あとから設定で変えられます', style: TextStyle(color: Colors.grey)),
          const SectionTitle('興味のあるカテゴリ'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final cat in kCats)
              FilterChip(
                avatar: Icon(catIcon(cat), size: 18, color: catColor(cat)),
                label: Text(cat),
                selected: cats.contains(cat),
                onSelected: (v) => setState(() {
                  if (v) {
                    cats.add(cat);
                  } else {
                    cats.remove(cat);
                  }
                }),
              ),
          ]),
          const SectionTitle('受け取る距離'),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 500, label: Text('500m')),
              ButtonSegment(value: 1000, label: Text('1km')),
              ButtonSegment(value: 2000, label: Text('2km')),
            ],
            selected: {distance},
            onSelectionChanged: (v) => setState(() => distance = v.first),
          ),
          const SizedBox(height: 6),
          Text('徒歩 約${walkMin(distance.toDouble())}分以内のお店の値下げが届きます', style: const TextStyle(fontSize: 12.5, color: Colors.grey)),
          const SectionTitle('お気に入り店舗（距離に関係なく届きます）'),
          for (final st in s.stores)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: fav.contains(st.id),
              onChanged: (v) => setState(() {
                if (v ?? false) {
                  fav.add(st.id);
                } else {
                  fav.remove(st.id);
                }
              }),
              title: Text(st.name),
              subtitle: Text('${st.address}・${minLabel(st.openMin)}〜${minLabel(st.closeMin)}'),
            ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: cats.isEmpty ? null : () => widget.c.finishSetup(cats: cats, distance: distance, fav: fav),
            child: const Text('この内容ではじめる'),
          ),
          if (cats.isEmpty) const Padding(padding: EdgeInsets.only(top: 8), child: Text('カテゴリを1つ以上選んでください', textAlign: TextAlign.center, style: TextStyle(color: kRed))),
        ]),
      ),
    );
  }
}

class _Login extends StatelessWidget {
  const _Login({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(24), children: [
          const SizedBox(height: 40),
          const Center(child: AppLogo()),
          const SizedBox(height: 16),
          const Text('ログイン', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 20),
          TextFormField(initialValue: '0000-0001-2345', decoration: const InputDecoration(labelText: '会員番号')),
          const SizedBox(height: 12),
          TextFormField(initialValue: 'demo1234', obscureText: true, decoration: const InputDecoration(labelText: 'パスワード')),
          const SizedBox(height: 20),
          FilledButton(onPressed: c.login, child: const Text('ログイン')),
          const SizedBox(height: 8),
          const Text('模擬アカウントの番号・パスワードは入力済みです', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.grey)),
        ]),
      ),
    );
  }
}

// ───────────── メイン ─────────────

class CustomerHome extends StatefulWidget {
  const CustomerHome({super.key, required this.c});
  final AppController c;
  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  int tab = 0;

  @override
  void initState() {
    super.initState();
    widget.c.openDeal.addListener(_onOpen);
  }

  @override
  void dispose() {
    widget.c.openDeal.removeListener(_onOpen);
    super.dispose();
  }

  void _onOpen() {
    final id = widget.c.openDeal.value;
    if (id == null || !mounted) return;
    widget.c.openDeal.value = null;
    Navigator.of(context).popUntil((r) => r.isFirst);
    final d = dealById(widget.c.s, id);
    if (d != null) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => DealPage(c: widget.c, id: d.id)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final unread = c.s.notices.where((n) => !n.read).length;
        final pages = [
          _HomeTab(c: c),
          _MapTab(c: c),
          _NoticeTab(c: c),
          _CardTab(c: c),
          _SettingsTab(c: c),
        ];
        return Scaffold(
          body: SafeArea(bottom: false, child: IndexedStack(index: tab, children: pages)),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: [
              const NavigationDestination(icon: Icon(Icons.local_offer_outlined), selectedIcon: Icon(Icons.local_offer), label: '値下げ'),
              const NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map), label: '地図'),
              NavigationDestination(
                icon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), child: const Icon(Icons.notifications_outlined)),
                selectedIcon: const Icon(Icons.notifications),
                label: 'お知らせ',
              ),
              const NavigationDestination(icon: Icon(Icons.badge_outlined), selectedIcon: Icon(Icons.badge), label: '会員証'),
              const NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: '設定'),
            ],
          ),
        );
      },
    );
  }
}

String placeName(AppState s) {
  final m = me(s);
  Place? best;
  var bd = 1e9;
  for (final p in kPlaces) {
    final d = distXY(m.x, m.y, p.x, p.y);
    if (d < bd) {
      bd = d;
      best = p;
    }
  }
  for (final st in s.stores) {
    if (distTo(m, st) <= kStoreDoor) return '${st.name.replaceFirst('$kBrand ', '')}の店内';
  }
  if (best != null && bd < 250) return '${best.name}付近';
  return 'みどり台';
}

class _HomeTab extends StatelessWidget {
  const _HomeTab({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final m = c.meM;
    final all = visibleDeals(s);
    final near = all.where((d) => d.status == 'active' && (distTo(m, storeById(s, d.storeId)) <= m.distance || m.fav.contains(d.storeId))).toList();
    final far = all.where((d) => d.status == 'active' && !near.contains(d)).toList();
    final sched = all.where((d) => d.status == 'scheduled').toList();
    final done = all.where((d) => d.status == 'soldout').toList();
    final stale = m.loc && s.now - m.locAt > s.rules.locTtl * 60000;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
      Row(children: [
        const AppLogo(size: 36),
        const SizedBox(width: 10),
        const Expanded(child: Text(kAppName, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900))),
        Text(hm(s.now), style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.grey)),
      ]),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: (m.loc ? kBlue : Colors.grey).withValues(alpha: .1), borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Icon(m.loc ? Icons.my_location : Icons.location_disabled, size: 18, color: m.loc ? kBlue : Colors.grey),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              !m.loc ? '位置情報がオフです。近くの値下げが届きません' : (stale ? '位置情報が古くなっています（${placeName(s)}）' : '現在地：${placeName(s)}'),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
          Text('${distLabel(m.distance.toDouble())}以内', style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ]),
      ),
      if (!m.notif)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: kOrange.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              const Icon(Icons.notifications_off, color: kOrange, size: 18),
              const SizedBox(width: 8),
              const Expanded(child: Text('通知がオフです。値下げはこの画面でのみ確認できます', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
              TextButton(onPressed: () => c.updatePrefs(notif: true), child: const Text('オンにする')),
            ]),
          ),
        ),
      SectionTitle('近くで値下げ中', trailing: Text('${near.length}件', style: const TextStyle(color: Colors.grey))),
      if (near.isEmpty)
        const _Empty(icon: Icons.search_off, text: 'いま近くで値下げ中の商品はありません。\n始まったら通知でお知らせします。'),
      for (final d in near) DealCard(c: c, d: d),
      if (sched.isNotEmpty) ...[
        const SectionTitle('これから始まるタイムセール'),
        for (final d in sched) DealCard(c: c, d: d),
      ],
      if (far.isNotEmpty) ...[
        const SectionTitle('ほかのお店（受け取る距離の外）'),
        for (final d in far) DealCard(c: c, d: d),
      ],
      if (done.isNotEmpty) ...[
        const SectionTitle('完売しました'),
        for (final d in done) DealCard(c: c, d: d),
      ],
    ]);
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(children: [
        Icon(icon, size: 40, color: Colors.grey),
        const SizedBox(height: 8),
        Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, height: 1.6)),
      ]),
    );
  }
}

class DealCard extends StatelessWidget {
  const DealCard({super.key, required this.c, required this.d});
  final AppController c;
  final Deal d;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final st = storeById(s, d.storeId);
    final dist = distTo(c.meM, st);
    final off = d.status != 'active' && d.status != 'scheduled';
    return Opacity(
      opacity: off ? .55 : 1,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DealPage(c: c, id: d.id))),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CatThumb(cat: d.cat, photo: d.photo, size: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    if (d.status == 'active' && d.isMikiri) OffBadge(percent: d.percent),
                    if (d.status == 'active' && !d.isMikiri) const Pill('タイムセール', color: kRed, icon: Icons.bolt),
                    if (d.status == 'scheduled') Pill('${hm(d.startAt)}から', color: kBlue, icon: Icons.schedule),
                    if (d.status == 'soldout') const Pill('完売', color: Colors.grey),
                    const SizedBox(width: 6),
                    if (c.s.me.saved.contains(d.id)) const Icon(Icons.bookmark, size: 16, color: kOrange),
                    const Spacer(),
                    Text('${distLabel(dist)}・徒歩${walkMin(dist)}分', style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
                  ]),
                  const SizedBox(height: 4),
                  Text(d.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 2),
                  PriceLine(d: d),
                  const SizedBox(height: 6),
                  Row(children: [
                    Expanded(child: Text(st.name.replaceFirst('$kBrand ', ''), style: const TextStyle(fontSize: 12, color: Colors.grey))),
                    if (d.status == 'active' && d.isMikiri) Text('残り${d.left}点・', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: kRed)),
                    if (d.status == 'active') Text(leftLabel(s, d), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// 値下げの詳細
class DealPage extends StatelessWidget {
  const DealPage({super.key, required this.c, required this.id});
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
        final st = storeById(s, d.storeId);
        final dist = distTo(c.meM, st);
        final saved = s.me.saved.contains(d.id);
        final gone = d.status == 'canceled';
        return Scaffold(
          appBar: AppBar(title: Text(d.isMikiri ? '値下げ商品' : 'タイムセール')),
          body: gone
              ? const _Empty(icon: Icons.block, text: 'この値下げは終了しました')
              : ListView(padding: const EdgeInsets.all(16), children: [
                  Stack(children: [
                    LayoutBuilder(builder: (context, cs) => CatThumb(cat: d.cat, photo: d.photo, size: cs.maxWidth > 400 ? 400 : cs.maxWidth)),
                    Positioned(left: 12, top: 12, child: d.isMikiri ? OffBadge(percent: d.percent, big: true) : const Pill('タイムセール', color: kRed, icon: Icons.bolt)),
                    if (d.photo) const Positioned(right: 12, bottom: 12, child: Pill('売場の写真', color: Colors.white)),
                  ]),
                  const SizedBox(height: 14),
                  Row(children: [
                    Pill(d.cat, color: catColor(d.cat), icon: catIcon(d.cat)),
                    const SizedBox(width: 6),
                    Pill(statusLabel(d), color: statusColor(d)),
                    if (d.extra > 0) ...[const SizedBox(width: 6), const Pill('さらに値下げ', color: kRed, icon: Icons.trending_down)],
                  ]),
                  const SizedBox(height: 8),
                  Text(d.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  PriceLine(d: d, big: true),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(children: [
                        Row(children: [
                          const Icon(Icons.timer_outlined, size: 20),
                          const SizedBox(width: 8),
                          Expanded(child: Text(d.status == 'scheduled' ? '${hm(d.startAt)}〜${hm(d.endAt)}' : '${hm(d.endAt)}まで')),
                          Text(d.status == 'scheduled' ? 'まもなく開始' : (d.status == 'active' ? leftLabel(s, d) : statusLabel(d)),
                              style: const TextStyle(fontWeight: FontWeight.w900, color: kRed)),
                        ]),
                        if (d.isMikiri) ...[
                          const SizedBox(height: 12),
                          Row(children: [
                            const Icon(Icons.inventory_2_outlined, size: 20),
                            const SizedBox(width: 8),
                            const Expanded(child: Text('残り')),
                            Text('${d.left} / ${d.qty}点', style: const TextStyle(fontWeight: FontWeight.w900)),
                          ]),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(value: d.qty == 0 ? 0 : d.left / d.qty, minHeight: 8, color: kRed, backgroundColor: kRed.withValues(alpha: .12)),
                          ),
                        ],
                      ]),
                    ),
                  ),
                  if (d.live) _ForecastCard(c: c, d: d),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.storefront, color: kGreen),
                      title: Text(st.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text('${distLabel(dist)}・徒歩約${walkMin(dist)}分・${storeOpen(s, st) ? '営業中' : '営業時間外'}（〜${minLabel(st.closeMin)}）'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StorePage(c: c, id: st.id))),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text('売場の値引きシールが目印です。キープは1人1点・15分までです。完売したら「行きたい」・キープ・道順を見た方にすぐお知らせします。',
                      style: TextStyle(fontSize: 12, color: Colors.grey, height: 1.6)),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => c.toggleSaved(d.id),
                        icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border, color: saved ? kOrange : null),
                        label: Text(saved ? '行きたい済み' : '行きたい'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          c.setHeading(d.id, true);
                          Navigator.of(context).push(MaterialPageRoute(builder: (_) => RoutePage(c: c, storeId: st.id)));
                        },
                        icon: const Icon(Icons.directions_walk),
                        label: const Text('道順'),
                      ),
                    ),
                  ]),
                ]),
        );
      },
    );
  }
}

/// 間に合い予報とキープ（差別化機能）
class _ForecastCard extends StatelessWidget {
  const _ForecastCard({required this.c, required this.d});
  final AppController c;
  final Deal d;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final m = c.meM;
    final f = forecast(s, d, m);
    final col = {'ok': kGreen, 'tight': kOrange, 'no': kRed, 'kept': kBlue}[f.verdict] ?? kGreen;
    final icon = {'ok': Icons.check_circle, 'tight': Icons.warning_amber_rounded, 'no': Icons.cancel, 'kept': Icons.lock_clock}[f.verdict] ?? Icons.check_circle;
    Keep? mine;
    for (final k in d.keeps) {
      if (k.memberId == kMeId) mine = k;
    }
    final st = storeById(s, d.storeId);
    final canKeep = d.isMikiri && (distTo(m, st) <= m.distance || m.fav.contains(st.id) || onCommute(s, m, st));
    return Card(
      color: col.withValues(alpha: .07),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: col),
            const SizedBox(width: 8),
            const Text('間に合い予報', style: TextStyle(fontWeight: FontWeight.w800)),
            const Spacer(),
            Text(f.label, style: TextStyle(fontWeight: FontWeight.w900, color: col)),
          ]),
          const SizedBox(height: 8),
          Text('到着予定 ${hm(f.arrival)}（徒歩${walkMin(distTo(m, st))}分）・先に着きそうな人 ${f.ahead}人・残り${d.left}点${d.keeps.isEmpty ? '' : '（キープ${d.keeps.length}点）'}',
              style: const TextStyle(fontSize: 12.5)),
          if (d.isMikiri) ...[
            const SizedBox(height: 10),
            if (mine != null)
              Row(children: [
                Expanded(
                  child: Text('キープ中：${hm(mine.until)}まで（あと${((mine.until - s.now) / 60000).ceil()}分）。レジで会員証をご提示ください',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: kBlue)),
                ),
                TextButton(onPressed: () => c.cancelKeep(d), child: const Text('取り消す')),
              ])
            else
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: kBlue),
                  onPressed: canKeep && d.left > 0 ? () => c.keepDeal(d) : null,
                  icon: const Icon(Icons.lock_clock),
                  label: Text(!canKeep ? 'キープは受け取る距離内・お気に入り店舗のみ' : (d.left > 0 ? '$kKeepMin分キープする（1点）' : '残りがないためキープできません')),
                ),
              ),
          ],
        ]),
      ),
    );
  }
}

/// 道順（アプリ内の簡易地図。実際の地図アプリは開かない）
class RoutePage extends StatelessWidget {
  const RoutePage({super.key, required this.c, required this.storeId});
  final AppController c;
  final String storeId;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final s = c.s;
        final st = storeById(s, storeId);
        final dist = distTo(c.meM, st);
        final here = dist <= kStoreDoor;
        return Scaffold(
          appBar: AppBar(title: Text(st.name.replaceFirst('$kBrand ', ''))),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            TownMap(s: s, routeTo: here ? null : st.id, focusStore: st.id),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: Metric('距離', distLabel(dist))),
              const SizedBox(width: 8),
              Expanded(child: Metric('徒歩', '約${walkMin(dist)}分')),
              const SizedBox(width: 8),
              Expanded(child: Metric('到着予定', hm(s.now + walkMin(dist) * 60000))),
            ]),
            const SizedBox(height: 14),
            if (here)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: kGreen.withValues(alpha: .12), borderRadius: BorderRadius.circular(14)),
                child: const Row(children: [
                  Icon(Icons.check_circle, color: kGreen),
                  SizedBox(width: 8),
                  Expanded(child: Text('お店に着きました。レジで会員証をご提示ください', style: TextStyle(fontWeight: FontWeight.w800))),
                ]),
              )
            else
              FilledButton.icon(
                onPressed: () {
                  c.arriveAt(st.id);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('お店に到着しました（位置を移動）')));
                },
                icon: const Icon(Icons.flag),
                label: const Text('お店に着いた（位置をお店に移動）'),
              ),
            const SizedBox(height: 8),
            const Text('※モックのため、実際の地図アプリ・GPSは使いません。「お店に着いた」で現在地がお店の入口に移動し、入店（ジオフェンス）が記録されます。',
                style: TextStyle(fontSize: 12, color: Colors.grey, height: 1.6)),
          ]),
        );
      },
    );
  }
}

class _MapTab extends StatelessWidget {
  const _MapTab({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final m = c.meM;
    final stores = [...s.stores.where((x) => x.listed)]..sort((a, b) => distTo(m, a).compareTo(distTo(m, b)));
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
      const Text('お店の地図', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      const SizedBox(height: 4),
      Text('青い円は受け取る距離（${distLabel(m.distance.toDouble())}）、赤い数字は値下げ中の件数です。お店をタップすると詳細を表示します。',
          style: const TextStyle(fontSize: 12, color: Colors.grey)),
      const SizedBox(height: 10),
      TownMap(
        s: s,
        onTapStore: (st) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StorePage(c: c, id: st.id))),
      ),
      const SectionTitle('近い順'),
      for (final st in stores)
        Card(
          child: ListTile(
            leading: CircleAvatar(backgroundColor: kGreen.withValues(alpha: .12), child: const Icon(Icons.storefront, color: kGreen)),
            title: Text(st.name.replaceFirst('$kBrand ', ''), style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text('${distLabel(distTo(m, st))}・${storeOpen(s, st) ? '営業中' : '営業時間外'}・値下げ中 ${s.deals.where((d) => d.storeId == st.id && d.live).length}件'),
            trailing: m.fav.contains(st.id) ? const Icon(Icons.star, color: kOrange) : const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StorePage(c: c, id: st.id))),
          ),
        ),
    ]);
  }
}

/// 店舗情報（APPBOXの店舗情報）
class StorePage extends StatelessWidget {
  const StorePage({super.key, required this.c, required this.id});
  final AppController c;
  final String id;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final s = c.s;
        final st = storeById(s, id);
        final fav = c.meM.fav.contains(st.id);
        final deals = s.deals.where((d) => d.storeId == st.id && (d.live || d.status == 'scheduled')).toList();
        return Scaffold(
          appBar: AppBar(title: const Text('店舗情報')),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            Text(st.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, children: [
              Pill(storeOpen(s, st) ? '営業中' : '営業時間外', color: storeOpen(s, st) ? kGreen : Colors.grey),
              Pill(distLabel(distTo(c.meM, st)), color: kBlue, icon: Icons.near_me),
            ]),
            const SizedBox(height: 12),
            TownMap(s: s, focusStore: st.id),
            const SizedBox(height: 12),
            Card(
              child: Column(children: [
                ListTile(leading: const Icon(Icons.schedule), title: Text('${minLabel(st.openMin)}〜${minLabel(st.closeMin)}'), subtitle: const Text('営業時間')),
                ListTile(leading: const Icon(Icons.place_outlined), title: Text(st.address), subtitle: const Text('住所')),
                ListTile(
                  leading: const Icon(Icons.call_outlined),
                  title: Text(st.phone),
                  subtitle: const Text('電話（モックのため発信しません）'),
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${st.phone} に発信します（モック）'))),
                ),
              ]),
            ),
            OutlinedButton.icon(
              onPressed: () => c.toggleFav(st.id),
              icon: Icon(fav ? Icons.star : Icons.star_border, color: fav ? kOrange : null),
              label: Text(fav ? 'お気に入り店舗（登録済み）' : 'お気に入り店舗に登録'),
            ),
            SectionTitle('このお店の値下げ', trailing: Text('${deals.length}件', style: const TextStyle(color: Colors.grey))),
            if (deals.isEmpty) const _Empty(icon: Icons.local_offer_outlined, text: '現在、値下げはありません'),
            for (final d in deals) DealCard(c: c, d: d),
          ]),
        );
      },
    );
  }
}

class _NoticeTab extends StatelessWidget {
  const _NoticeTab({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
      Row(children: [
        const Expanded(child: Text('お知らせ', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900))),
        TextButton(onPressed: s.notices.any((n) => !n.read) ? c.readAll : null, child: const Text('すべて既読')),
      ]),
      Text('今日の受信 ${recvToday(s, c.meM)} / ${s.rules.memberDailyCap}通（1日の上限）', style: const TextStyle(fontSize: 12, color: Colors.grey)),
      const SizedBox(height: 8),
      if (s.notices.isEmpty) const _Empty(icon: Icons.notifications_none, text: 'まだお知らせはありません。\n近くで値下げが始まると届きます。'),
      for (final n in s.notices)
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: (n.kind == 'geo' ? kBlue : (n.kind == 'soldout' ? Colors.grey : kRed)).withValues(alpha: .12),
              child: Icon(
                  n.kind == 'geo'
                      ? Icons.near_me
                      : (n.kind == 'soldout' ? Icons.remove_shopping_cart : (n.kind == 'again' || n.kind == 'auto' ? Icons.trending_down : Icons.local_offer)),
                  color: n.kind == 'geo' ? kBlue : (n.kind == 'soldout' ? Colors.grey : kRed)),
            ),
            title: Text(n.title, style: TextStyle(fontWeight: n.read ? FontWeight.w500 : FontWeight.w900, fontSize: 14)),
            subtitle: Text('${n.body}\n${dateLabel(n.at)} ${hm(n.at)}', style: const TextStyle(fontSize: 12.5)),
            isThreeLine: true,
            trailing: n.read ? null : const Icon(Icons.circle, size: 10, color: kRed),
            onTap: () {
              c.readNotice(n);
              if (n.kind == 'geo') {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => StorePage(c: c, id: n.storeId)));
              } else {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => DealPage(c: c, id: n.dealId)));
              }
            },
          ),
        ),
    ]);
  }
}

class _CardTab extends StatelessWidget {
  const _CardTab({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final m = c.meM;
    final saving = s.me.purchases.fold<int>(0, (a, p) => a + (p.price - p.sale) * p.qty);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
      const Text('会員証', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [kGreen, Color(0xFF087F5B)]),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Text(kBrand, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
            const Spacer(),
            Text(m.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: const Column(children: [
              FakeBarcode(code: '0000-0001-2345'),
              SizedBox(height: 6),
              Text('0000 0001 2345', style: TextStyle(color: Colors.black, letterSpacing: 3, fontWeight: FontWeight.w700)),
            ]),
          ),
          const SizedBox(height: 10),
          const Text('お会計のときにご提示ください', style: TextStyle(color: Colors.white70, fontSize: 12)),
        ]),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: Metric('値下げでおトクになった金額', yen(saving), color: kRed)),
        const SizedBox(width: 8),
        Expanded(child: Metric('値下げ品の購入', '${s.me.purchases.length}回')),
      ]),
      const SizedBox(height: 8),
      _RescueCard(count: s.me.purchases.fold<int>(0, (a, p) => a + (p.price > 0 ? p.qty : 0))),
      const SectionTitle('購入履歴'),
      if (s.me.purchases.isEmpty) const _Empty(icon: Icons.receipt_long, text: 'まだ購入はありません'),
      for (final p in s.me.purchases)
        Card(
          child: ListTile(
            title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${storeById(s, p.storeId).name.replaceFirst('$kBrand ', '')}・${dateLabel(p.at)} ${hm(p.at)}'),
            trailing: p.price > 0
                ? Text('${yen(p.sale * p.qty)}\n${yen((p.price - p.sale) * p.qty)}おトク', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w800))
                : Text('×${p.qty}'),
          ),
        ),
    ]);
  }
}

/// フードロス削減の見える化（救った食品とバッジ）
class _RescueCard extends StatelessWidget {
  const _RescueCard({required this.count});
  final int count;
  @override
  Widget build(BuildContext context) {
    const levels = [(1, 'はじめの一歩'), (5, 'もったいないハンター'), (10, 'フードレスキュー名人')];
    var next = levels.firstWhere((l) => l.$1 > count, orElse: () => (0, ''));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.eco, color: kGreen),
            const SizedBox(width: 6),
            const Expanded(child: Text('あなたが救った食品', style: TextStyle(fontWeight: FontWeight.w800))),
            Text('$count点', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: kGreen)),
          ]),
          const SizedBox(height: 4),
          Text(next.$1 == 0 ? 'すべてのバッジを獲得しました' : 'あと${next.$1 - count}点で「${next.$2}」バッジ',
              style: const TextStyle(fontSize: 12.5, color: Colors.grey)),
          const SizedBox(height: 10),
          Row(children: [
            for (final l in levels)
              Expanded(
                child: Column(children: [
                  Icon(Icons.workspace_premium, size: 32, color: count >= l.$1 ? kOrange : Colors.grey.withValues(alpha: .35)),
                  Text(l.$2, textAlign: TextAlign.center, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: count >= l.$1 ? null : Colors.grey)),
                ]),
              ),
          ]),
        ]),
      ),
    );
  }
}

class _SettingsTab extends StatelessWidget {
  const _SettingsTab({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final m = c.meM;
    final times = [for (var h = 6; h <= 24; h++) h * 60];
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
      const Text('設定', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      const SectionTitle('通知と位置情報'),
      Card(
        child: Column(children: [
          SwitchListTile(
            value: m.notif,
            onChanged: (v) async {
              if (v) {
                final r = await osDialog(context, title: '通知をオンにしますか？', body: '「設定」アプリの通知を許可します（モック）', yes: '許可', no: 'キャンセル');
                if (r == true) c.updatePrefs(notif: true);
              } else {
                c.updatePrefs(notif: false);
              }
            },
            title: const Text('値下げの通知'),
            subtitle: const Text('近くのお店で値下げが始まったらお知らせ'),
          ),
          SwitchListTile(
            value: m.loc,
            onChanged: (v) async {
              if (v) {
                final r = await osDialog(context, title: '位置情報をオンにしますか？', body: '「設定」アプリで位置情報を許可します（モック）', yes: 'アプリの使用中は許可', no: 'キャンセル');
                if (r == true) c.updatePrefs(loc: true);
              } else {
                c.updatePrefs(loc: false);
              }
            },
            title: const Text('位置情報'),
            subtitle: const Text('オフにすると、お気に入り店舗の値下げだけ届きます'),
          ),
        ]),
      ),
      const SectionTitle('受け取る距離'),
      SegmentedButton<int>(
        segments: const [
          ButtonSegment(value: 500, label: Text('500m')),
          ButtonSegment(value: 1000, label: Text('1km')),
          ButtonSegment(value: 2000, label: Text('2km')),
        ],
        selected: {m.distance},
        onSelectionChanged: (v) => c.updatePrefs(distance: v.first),
      ),
      const SectionTitle('帰り道モード'),
      Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 8, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: m.commute,
              onChanged: c.setCommute,
              title: const Text('帰り道のお店も受け取る'),
              subtitle: Text('会社（オフィス街）→ 自宅の道から${kRouteWidth}m以内のお店の値下げを、帰る時間帯だけお知らせします'),
            ),
            if (m.commute) ...[
              Row(children: [
                const Text('帰る時間帯 '),
                DropdownButton<int>(
                  value: times.contains(m.commFrom) ? m.commFrom : 17 * 60,
                  items: [for (final t in times) DropdownMenuItem(value: t, child: Text(minLabel(t)))],
                  onChanged: (v) => c.setCommuteTime(v ?? m.commFrom, m.commTo),
                ),
                const Text(' 〜 '),
                DropdownButton<int>(
                  value: times.contains(m.commTo) ? m.commTo : 20 * 60,
                  items: [for (final t in times) DropdownMenuItem(value: t, child: Text(minLabel(t)))],
                  onChanged: (v) => c.setCommuteTime(m.commFrom, v ?? m.commTo),
                ),
              ]),
              const SizedBox(height: 6),
              TownMap(s: s, showCommute: true),
              const SizedBox(height: 4),
              Text('道沿いのお店：${s.stores.where((st) => segDist(st.x, st.y, m.ox, m.oy, m.hx, m.hy) <= kRouteWidth).map((st) => st.name.replaceFirst('$kBrand ', '')).join('・')}',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            ],
          ]),
        ),
      ),
      const SectionTitle('興味のあるカテゴリ'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final cat in kCats)
          FilterChip(
            avatar: Icon(catIcon(cat), size: 18, color: catColor(cat)),
            label: Text(cat),
            selected: m.cats.contains(cat),
            onSelected: (v) {
              final next = [...m.cats];
              if (v) {
                next.add(cat);
              } else {
                next.remove(cat);
              }
              if (next.isEmpty) {
                c.say('カテゴリは1つ以上選んでください');
                return;
              }
              c.updatePrefs(cats: next);
            },
          ),
      ]),
      const SectionTitle('受け取る時間帯'),
      Row(children: [
        Expanded(
          child: DropdownButtonFormField<int>(
            initialValue: times.contains(m.fromMin) ? m.fromMin : 9 * 60,
            items: [for (final t in times) DropdownMenuItem(value: t, child: Text(minLabel(t)))],
            onChanged: (v) => c.updatePrefs(fromMin: v),
            decoration: const InputDecoration(labelText: 'から'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: DropdownButtonFormField<int>(
            initialValue: times.contains(m.toMin) ? m.toMin : 21 * 60,
            items: [for (final t in times) DropdownMenuItem(value: t, child: Text(minLabel(t)))],
            onChanged: (v) => c.updatePrefs(toMin: v),
            decoration: const InputDecoration(labelText: 'まで'),
          ),
        ),
      ]),
      const SectionTitle('お気に入り店舗'),
      Card(
        child: Column(children: [
          for (final st in s.stores.where((x) => x.listed))
            SwitchListTile(
              value: m.fav.contains(st.id),
              onChanged: (_) => c.toggleFav(st.id),
              title: Text(st.name.replaceFirst('$kBrand ', '')),
              subtitle: const Text('距離に関係なく値下げを受け取る'),
            ),
        ]),
      ),
      const SectionTitle('その他'),
      Card(
        child: Column(children: [
          ListTile(
            leading: const Icon(Icons.storefront),
            title: const Text('店舗一覧'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => Scaffold(
                      appBar: AppBar(title: const Text('店舗一覧')),
                      body: ListView(padding: const EdgeInsets.all(16), children: [
                        for (final st in s.stores.where((x) => x.listed))
                          Card(
                            child: ListTile(
                              title: Text(st.name),
                              subtitle: Text('${st.address}・${minLabel(st.openMin)}〜${minLabel(st.closeMin)}'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StorePage(c: c, id: st.id))),
                            ),
                          ),
                      ]),
                    ))),
          ),
          const ListTile(leading: Icon(Icons.description_outlined), title: Text('利用規約・プライバシーポリシー'), subtitle: Text('2026年12月版（モック）')),
          ListTile(leading: const Icon(Icons.logout), title: const Text('ログアウト'), onTap: c.logout),
        ]),
      ),
      const SizedBox(height: 10),
      const Center(child: Text('$kAppName  ver 0.9.0（モック）', style: TextStyle(fontSize: 12, color: Colors.grey))),
    ]);
  }
}

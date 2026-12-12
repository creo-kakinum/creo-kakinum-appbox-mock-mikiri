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
        Widget w;
        if (!a.agreed) {
          w = _Welcome(c: c);
        } else if (!a.locAsked) {
          w = _AskLocation(c: c);
        } else if (!a.notifAsked) {
          w = _AskNotif(c: c);
        } else if (!a.setupDone) {
          w = _Setup(c: c);
        } else if (!a.loggedIn) {
          w = _Login(c: c);
        } else {
          w = Navigator(
            key: navKey,
            onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => CustomerHome(c: c)),
          );
        }
        return KeyedSubtree(key: ValueKey('cust-${c.s.meId}-${w.runtimeType}'), child: w);
      },
    );
  }
}

// ───────────── 初回起動 ─────────────

/// 初回案内のイラスト（ジオフェンスの輪・値引きシール）
class _HeroArt extends StatelessWidget {
  const _HeroArt({this.icon = Icons.storefront_rounded, this.sticker = true, this.height = 250});
  final IconData icon;
  final bool sticker;
  final double height;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Stack(alignment: Alignment.center, children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF12A06D), kGreenDeep]),
          ),
        ),
        Positioned.fill(child: ClipRRect(borderRadius: BorderRadius.circular(32), child: CustomPaint(painter: RingsPainter()))),
        Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .25), blurRadius: 24, offset: const Offset(0, 10))],
          ),
          child: Icon(icon, size: 44, color: kGreen),
        ),
        if (sticker) const Positioned(right: 36, top: 30, child: Sticker(percent: 30, size: 64, angle: .2)),
        if (sticker) const Positioned(left: 34, bottom: 34, child: Sticker(percent: 50, size: 52, angle: -.25)),
      ]),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots(this.index);
  final int index;
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      for (var i = 0; i < 4; i++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: i == index ? 22 : 7,
          height: 7,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(color: i == index ? kGreen : lineColor(context), borderRadius: BorderRadius.circular(9)),
        ),
    ]);
  }
}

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
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 16), children: [
              const _Dots(0),
              const SizedBox(height: 16),
              const _HeroArt(),
              const SizedBox(height: 24),
              const Text('近くのお店の「値下げ」が\nいちばんに届く。', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, height: 1.35)),
              const SizedBox(height: 8),
              Text('$kBrandの見切り品・タイムセールを、お店の近くにいるときだけお知らせします。', style: TextStyle(color: mutedColor(context), height: 1.7)),
              const SizedBox(height: 18),
              const _Feature(Icons.near_me_rounded, '行ける距離のお得だけ', '近くにいるときだけ届くから、通知が多すぎない'),
              const _Feature(Icons.lock_clock_rounded, '間に合うか、すぐわかる', '残り数と到着予定で予報。15分のキープも'),
              const _Feature(Icons.eco_rounded, '食品ロスを減らす', 'あなたが救った食品の数が会員証に'),
              const SizedBox(height: 10),
              Panel(
                color: softColor(context),
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 6),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('利用規約・プライバシーポリシー（要約）', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5)),
                  const SizedBox(height: 4),
                  Text('・位置情報は、近くのお店の値下げをお知らせするためだけに使います\n・位置の履歴は保存しません\n・通知と位置情報は、設定からいつでもオフにできます',
                      style: TextStyle(fontSize: 12.5, height: 1.75, color: mutedColor(context))),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: ok,
                    onChanged: (v) => setState(() => ok = v ?? false),
                    title: const Text('同意する', style: TextStyle(fontWeight: FontWeight.w900)),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ]),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: SizedBox(width: double.infinity, child: FilledButton(onPressed: ok ? widget.c.agree : null, child: const Text('はじめる'))),
          ),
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
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(children: [
        IconDot(icon, size: 44),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
            Text(sub, style: TextStyle(fontSize: 12.5, color: mutedColor(context))),
          ]),
        ),
      ]),
    );
  }
}

class _Explain extends StatelessWidget {
  const _Explain({required this.icon, required this.title, required this.body, required this.onPressed, required this.step});
  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onPressed;
  final int step;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _Dots(step),
            const SizedBox(height: 16),
            Expanded(flex: 5, child: _HeroArt(icon: icon, sticker: false, height: double.infinity)),
            const SizedBox(height: 26),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            Text(body, textAlign: TextAlign.center, style: TextStyle(color: mutedColor(context), height: 1.8)),
            const Spacer(flex: 2),
            FilledButton(onPressed: onPressed, child: const Text('次へ')),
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
      step: 1,
      icon: Icons.near_me_rounded,
      title: '位置情報をオンにしてください',
      body: 'お店の近くにいるときだけ、値下げをお知らせします。\n位置の履歴は保存しません。',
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
      step: 2,
      icon: Icons.notifications_active_rounded,
      title: '通知をオンにしてください',
      body: '値下げは数が少なく、すぐ売り切れます。\n近くで始まったら、すぐにお知らせします。',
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
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 16), children: [
              const _Dots(3),
              const SizedBox(height: 18),
              const Text('受け取る値下げを選ぶ', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
              Text('あとからマイページで変えられます', style: TextStyle(color: mutedColor(context))),
              const SectionTitle('好きなカテゴリ'),
              CatGrid(
                selected: cats,
                onTap: (cat) => setState(() {
                  if (cats.contains(cat)) {
                    cats.remove(cat);
                  } else {
                    cats.add(cat);
                  }
                }),
              ),
              const SectionTitle('受け取る距離'),
              DistancePicker(value: distance, onChanged: (v) => setState(() => distance = v)),
              const SectionTitle('お気に入り店舗', sub: '距離に関係なく値下げが届きます'),
              for (final st in s.stores)
                SelectRow(
                  on: fav.contains(st.id),
                  title: st.name.replaceFirst('$kBrand ', ''),
                  sub: '${st.address}・${minLabel(st.openMin)}〜${minLabel(st.closeMin)}',
                  onTap: () => setState(() {
                    if (fav.contains(st.id)) {
                      fav.remove(st.id);
                    } else {
                      fav.add(st.id);
                    }
                  }),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: cats.isEmpty ? null : () => widget.c.finishSetup(cats: cats, distance: distance, fav: fav),
                child: Text(cats.isEmpty ? 'カテゴリを1つ以上選んでください' : 'この内容ではじめる'),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// カテゴリの選択（3列のタイル）
class CatGrid extends StatelessWidget {
  const CatGrid({super.key, required this.selected, required this.onTap});
  final List<String> selected;
  final ValueChanged<String> onTap;
  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.05,
      children: [
        for (final cat in kCats)
          Builder(builder: (context) {
            final on = selected.contains(cat);
            final col = catColor(cat);
            return Material(
              color: on ? col.withValues(alpha: .12) : cardColor(context),
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => onTap(cat),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: on ? col : lineColor(context), width: on ? 2 : 1)),
                  child: Stack(children: [
                    Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(catIcon(cat), color: col, size: 30),
                        const SizedBox(height: 6),
                        Text(catShort(cat), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                      ]),
                    ),
                    if (on) Positioned(right: 7, top: 7, child: Icon(Icons.check_circle_rounded, size: 18, color: col)),
                  ]),
                ),
              ),
            );
          }),
      ],
    );
  }
}

/// 受け取る距離（輪の大きさで見せる）
class DistancePicker extends StatelessWidget {
  const DistancePicker({super.key, required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      for (final v in const [500, 1000, 2000])
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: v == 2000 ? 0 : 8),
            child: Material(
              color: value == v ? kGreen : cardColor(context),
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => onChanged(v),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: value == v ? kGreen : lineColor(context))),
                  child: Column(children: [
                    SizedBox(
                      height: 32,
                      child: Center(
                        child: Container(
                          width: v == 500 ? 14 : (v == 1000 ? 22 : 31),
                          height: v == 500 ? 14 : (v == 1000 ? 22 : 31),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: value == v ? Colors.white : kGreen, width: 2),
                            color: (value == v ? Colors.white : kGreen).withValues(alpha: .15),
                          ),
                        ),
                      ),
                    ),
                    Text(distLabel(v.toDouble()), style: TextStyle(fontWeight: FontWeight.w900, color: value == v ? Colors.white : null)),
                    Text('徒歩${walkMin(v.toDouble())}分', style: TextStyle(fontSize: 11, color: value == v ? Colors.white70 : mutedColor(context))),
                  ]),
                ),
              ),
            ),
          ),
        ),
    ]);
  }
}

/// お気に入り店舗などの選択行
class SelectRow extends StatelessWidget {
  const SelectRow({super.key, required this.on, required this.title, required this.sub, required this.onTap});
  final bool on;
  final String title;
  final String sub;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: on ? kOrange.withValues(alpha: .08) : cardColor(context),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: on ? kOrange : lineColor(context), width: on ? 2 : 1)),
            child: Row(children: [
              IconDot(Icons.storefront_rounded, color: on ? kOrange : mutedColor(context)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
                  Text(sub, style: TextStyle(fontSize: 12, color: mutedColor(context))),
                ]),
              ),
              Icon(on ? Icons.star_rounded : Icons.star_border_rounded, color: on ? kOrange : mutedColor(context), size: 28),
            ]),
          ),
        ),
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
          const SizedBox(height: 30),
          const Center(child: AppLogo(size: 76)),
          const SizedBox(height: 14),
          const Text('おかえりなさい', textAlign: TextAlign.center, style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
          Text('$kBrand 会員でログイン', textAlign: TextAlign.center, style: TextStyle(color: mutedColor(context))),
          const SizedBox(height: 24),
          TextFormField(initialValue: '0000-0001-2345', decoration: const InputDecoration(labelText: '会員番号', prefixIcon: Icon(Icons.badge_rounded))),
          const SizedBox(height: 12),
          TextFormField(initialValue: 'demo1234', obscureText: true, decoration: const InputDecoration(labelText: 'パスワード', prefixIcon: Icon(Icons.lock_rounded))),
          const SizedBox(height: 20),
          FilledButton(onPressed: c.login, child: const Text('ログイン')),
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
    if (id.startsWith('store:')) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => StorePage(c: widget.c, id: id.substring(6))));
      return;
    }
    if (dealById(widget.c.s, id) != null) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => DealPage(c: widget.c, id: id)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final unread = myNotices(c.s).where((n) => !n.read).length;
        void go(int i) => setState(() => tab = i);
        final pages = [
          _HomeTab(c: c, go: go),
          _MapTab(c: c),
          _NoticeTab(c: c),
          _CardTab(c: c),
          _SettingsTab(c: c),
        ];
        return Scaffold(
          body: SafeArea(bottom: false, child: IndexedStack(index: tab, children: pages)),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: go,
            destinations: [
              const NavigationDestination(icon: Icon(Icons.local_offer_outlined), selectedIcon: Icon(Icons.local_offer_rounded), label: '値下げ'),
              const NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map_rounded), label: '地図'),
              NavigationDestination(
                icon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), child: const Icon(Icons.notifications_none_rounded)),
                selectedIcon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), child: const Icon(Icons.notifications_rounded)),
                label: 'お知らせ',
              ),
              const NavigationDestination(icon: Icon(Icons.credit_card_outlined), selectedIcon: Icon(Icons.credit_card_rounded), label: '会員証'),
              const NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'マイページ'),
            ],
          ),
        );
      },
    );
  }
}

String placeName(AppState s) {
  final m = me(s);
  for (final st in s.stores) {
    if (distTo(m, st) <= kStoreDoor) return '${st.name.replaceFirst('$kBrand ', '')}の店内';
  }
  Place? best;
  var bd = 1e9;
  for (final p in kPlaces) {
    final d = distXY(m.x, m.y, p.x, p.y);
    if (d < bd) {
      bd = d;
      best = p;
    }
  }
  if (best != null && bd < 250) return '${best.name}付近';
  return 'みどり台';
}

String shortLeft(AppState s, Deal d) {
  final ms = d.endAt - s.now;
  if (ms <= 0) return '終了';
  final m = ms ~/ 60000;
  if (m >= 60) return 'あと${m ~/ 60}時間${m % 60 > 0 ? '${m % 60}分' : ''}';
  return 'あと$m:${two((ms % 60000) ~/ 1000)}';
}

class _HomeTab extends StatefulWidget {
  const _HomeTab({required this.c, required this.go});
  final AppController c;
  final ValueChanged<int> go;
  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  String filter = '';

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final s = c.s;
    final m = c.meM;
    bool reach(Deal d) {
      final st = storeById(s, d.storeId);
      return (m.loc && distTo(m, st) <= m.distance) || m.fav.contains(d.storeId) || onCommute(s, m, st);
    }

    final all = visibleDeals(s).where((d) => filter.isEmpty || d.cat == filter).toList();
    final near = all.where((d) => d.status == 'active' && reach(d)).toList();
    final far = all.where((d) => d.status == 'active' && !reach(d)).toList();
    final sched = all.where((d) => d.status == 'scheduled').toList();
    final done = all.where((d) => d.status == 'soldout').toList();
    final nearAll = visibleDeals(s).where((d) => d.status == 'active' && reach(d)).toList();
    final unread = myNotices(s).where((n) => !n.read).length;
    final stale = m.loc && s.now - m.locAt > s.rules.locTtl * 60000;
    return ListView(padding: const EdgeInsets.fromLTRB(18, 10, 18, 28), children: [
      Row(children: [
        const AppLogo(size: 34),
        const SizedBox(width: 9),
        const Text(kAppName, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: 1)),
        const Spacer(),
        IconButton.filledTonal(
          onPressed: () => widget.go(2),
          icon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), child: const Icon(Icons.notifications_none_rounded)),
        ),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        Icon(m.loc ? Icons.near_me_rounded : Icons.location_off_rounded, size: 16, color: m.loc ? (stale ? kOrange : kBlue) : mutedColor(context)),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            !m.loc
                ? '位置情報オフ・お気に入り店舗の値下げだけ届きます'
                : (stale ? '位置情報が古くなっています（${placeName(s)}）' : '${placeName(s)}・${distLabel(m.distance.toDouble())}以内${m.commute ? '・帰り道モード' : ''}'),
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: mutedColor(context)),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ]),
      const SizedBox(height: 12),
      _HomeHero(c: c, deals: nearAll),
      if (!m.notif)
        Panel(
          margin: const EdgeInsets.only(top: 12),
          color: kOrange.withValues(alpha: .12),
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
          child: Row(children: [
            const Icon(Icons.notifications_off_rounded, color: kOrange, size: 20),
            const SizedBox(width: 8),
            const Expanded(child: Text('通知がオフです。値下げはこの画面でのみ確認できます', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800))),
            TextButton(onPressed: () => c.updatePrefs(notif: true), child: const Text('オンにする')),
          ]),
        ),
      const SizedBox(height: 14),
      SizedBox(
        height: 38,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          _FilterChip(label: 'すべて', on: filter.isEmpty, onTap: () => setState(() => filter = '')),
          for (final cat in kCats)
            _FilterChip(label: catShort(cat), icon: catIcon(cat), color: catColor(cat), on: filter == cat, onTap: () => setState(() => filter = filter == cat ? '' : cat)),
        ]),
      ),
      SectionTitle('近くで値下げ中', trailing: Text('${near.length}件', style: TextStyle(color: mutedColor(context), fontWeight: FontWeight.w800))),
      if (near.isEmpty)
        Empty(icon: Icons.local_offer_outlined, text: filter.isEmpty ? 'いま近くで値下げ中の商品はありません。\n始まったら通知でお知らせします。' : '${catShort(filter)}の値下げは、いまありません'),
      for (final d in near) DealCard(c: c, d: d),
      if (sched.isNotEmpty) ...[
        const SectionTitle('これから始まるタイムセール'),
        SizedBox(
          height: 128,
          child: ListView(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, children: [for (final d in sched) _SaleCard(c: c, d: d)]),
        ),
      ],
      if (far.isNotEmpty) ...[
        SectionTitle('ほかのお店', sub: '受け取る距離の外。通知は届きません', trailing: Text('${far.length}件', style: TextStyle(color: mutedColor(context), fontWeight: FontWeight.w800))),
        for (final d in far) DealCard(c: c, d: d),
      ],
      if (done.isNotEmpty) ...[
        const SectionTitle('完売しました'),
        for (final d in done) DealCard(c: c, d: d),
      ],
    ]);
  }
}

/// ホームの見出し（いま近くで○件値下げ中）
class _HomeHero extends StatelessWidget {
  const _HomeHero({required this.c, required this.deals});
  final AppController c;
  final List<Deal> deals;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final m = c.meM;
    Deal? nearest;
    var nd = 1e9;
    var maxOff = 0;
    for (final d in deals) {
      final dd = distTo(m, storeById(s, d.storeId));
      if (dd < nd) {
        nd = dd;
        nearest = d;
      }
      if (d.isMikiri && d.percent > maxOff) maxOff = d.percent;
    }
    final target = nearest;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF12A06D), kGreenDeep]),
        boxShadow: [BoxShadow(color: kGreen.withValues(alpha: .3), blurRadius: 24, offset: const Offset(0, 10))],
      ),
      child: Stack(children: [
        Positioned(right: -60, top: -60, bottom: -60, width: 220, child: CustomPaint(painter: RingsPainter())),
        if (maxOff > 0) Positioned(right: 18, top: 16, child: Sticker(percent: maxOff, size: 62, angle: .18)),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('いま近くで', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w800, fontSize: 13)),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('${deals.length}', style: const TextStyle(color: Colors.white, fontSize: 54, fontWeight: FontWeight.w900, height: 1, fontFeatures: [FontFeature.tabularFigures()])),
              const SizedBox(width: 6),
              const Padding(padding: EdgeInsets.only(bottom: 6), child: Text('件 値下げ中', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18))),
            ]),
            const SizedBox(height: 10),
            if (target != null)
              Material(
                color: Colors.white.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DealPage(c: c, id: target.id))),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                    child: Row(children: [
                      const Icon(Icons.directions_walk_rounded, color: Colors.white, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text('いちばん近い：${dealHeadline(target)}・徒歩${walkMin(nd)}分',
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5)),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: Colors.white),
                    ]),
                  ),
                ),
              )
            else
              const Text('始まったら、すぐに通知でお知らせします', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
          ]),
        ),
      ]),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.on, required this.onTap, this.icon, this.color = kGreen});
  final String label;
  final bool on;
  final VoidCallback onTap;
  final IconData? icon;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final ink = isDark(context) ? Colors.white : kInk;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: on ? ink : cardColor(context),
        borderRadius: BorderRadius.circular(99),
        child: InkWell(
          borderRadius: BorderRadius.circular(99),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), border: Border.all(color: on ? ink : lineColor(context))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[Icon(icon, size: 16, color: on ? (isDark(context) ? kInk : Colors.white) : color), const SizedBox(width: 4)],
              Text(label, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: on ? (isDark(context) ? kInk : Colors.white) : null)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// 値札の形の値下げカード
class DealCard extends StatelessWidget {
  const DealCard({super.key, required this.c, required this.d});
  final AppController c;
  final Deal d;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final st = storeById(s, d.storeId);
    final dist = distTo(c.meM, st);
    final live = d.status == 'active';
    final urgent = live && d.endAt - s.now < 30 * 60000;
    final kept = d.keeps.any((k) => k.memberId == s.meId);
    return TagCard(
      dim: !live && d.status != 'scheduled',
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DealPage(c: c, id: d.id))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 84,
          height: 84,
          child: Stack(clipBehavior: Clip.none, children: [
            CatThumb(cat: d.cat, photo: d.photo, size: 84, radius: 16),
            if (live && d.isMikiri) Positioned(left: -10, top: -10, child: Sticker(percent: d.percent, size: 42)),
            if (d.status == 'soldout')
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: .45), borderRadius: BorderRadius.circular(16)),
                  alignment: Alignment.center,
                  child: const Text('完売', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
                ),
              ),
          ]),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text('${st.name.replaceFirst('$kBrand ', '')}・${distLabel(dist)}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: mutedColor(context), fontWeight: FontWeight.w700)),
              ),
              if (kept)
                const Pill('キープ中', color: kBlue, icon: Icons.lock_clock_rounded)
              else if (s.me.saved.contains(d.id))
                const Icon(Icons.bookmark_rounded, size: 16, color: kOrange),
            ]),
            const SizedBox(height: 2),
            Text(d.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5, height: 1.3)),
            if (allergyHit(c.meM, d).isNotEmpty || watchHit(c.meM, d).isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(spacing: 4, runSpacing: 4, children: [
                  if (watchHit(c.meM, d).isNotEmpty) Pill('ほしいもの', color: kOrange, icon: Icons.notifications_active_rounded),
                  if (allergyHit(c.meM, d).isNotEmpty) Pill('${allergyHit(c.meM, d).join('・')}を含む', color: kRed, icon: Icons.warning_amber_rounded),
                ]),
              ),
            const SizedBox(height: 4),
            if (d.isMikiri)
              PriceLine(d: d)
            else
              Text(d.status == 'scheduled' ? '${hm(d.startAt)}〜${hm(d.endAt)}・${d.percent}%引き' : '対象商品がレジで${d.percent}%引き',
                  style: const TextStyle(color: kRed, fontWeight: FontWeight.w900, fontSize: 13.5)),
            const SizedBox(height: 7),
            Row(children: [
              if (live && d.isMikiri) ...[
                StockDots(left: d.left, qty: d.qty),
                const SizedBox(width: 2),
                Text('残り${d.left}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: kRed)),
              ],
              const Spacer(),
              if (live) TimeChip(text: shortLeft(s, d), urgent: urgent),
              if (d.status == 'scheduled') TimeChip(text: '${hm(d.startAt)}開始', icon: Icons.event_rounded),
            ]),
          ]),
        ),
      ]),
    );
  }
}

/// 予約中のタイムセール（横スクロール）
class _SaleCard extends StatelessWidget {
  const _SaleCard({required this.c, required this.d});
  final AppController c;
  final Deal d;
  @override
  Widget build(BuildContext context) {
    final st = storeById(c.s, d.storeId);
    final col = catColor(d.cat);
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: SizedBox(
        width: 260,
        child: Panel(
          margin: EdgeInsets.zero,
          padding: EdgeInsets.zero,
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DealPage(c: c, id: d.id))),
          child: Row(children: [
            Container(
              width: 78,
              decoration: BoxDecoration(color: col, borderRadius: const BorderRadius.horizontal(left: Radius.circular(20))),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(hm(d.startAt), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 19, fontFeatures: [FontFeature.tabularFigures()])),
                const Text('スタート', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w800, fontSize: 10.5)),
                const SizedBox(height: 8),
                Icon(catIcon(d.cat), color: Colors.white, size: 26),
              ]),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Pill('タイムセール', color: kRed, icon: Icons.bolt_rounded),
                  const SizedBox(height: 6),
                  Text(d.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, height: 1.3)),
                  const SizedBox(height: 4),
                  Text('${st.name.replaceFirst('$kBrand ', '')}・〜${hm(d.endAt)}', style: TextStyle(fontSize: 11.5, color: mutedColor(context), fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          ]),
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
        if (d == null || d.status == 'canceled') {
          return Scaffold(appBar: AppBar(), body: const Empty(icon: Icons.block_rounded, text: 'この値下げは終了しました'));
        }
        final st = storeById(s, d.storeId);
        final dist = distTo(c.meM, st);
        final saved = s.me.saved.contains(d.id);
        final live = d.status == 'active';
        final urgent = live && d.endAt - s.now < 30 * 60000;
        final top = MediaQuery.of(context).padding.top;
        return Scaffold(
          body: ListView(padding: EdgeInsets.zero, children: [
            SizedBox(
              height: 290 + top,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(child: LayoutBuilder(builder: (context, cs) => CatThumb(cat: d.cat, photo: d.photo, size: cs.maxWidth, height: cs.maxHeight, radius: 0))),
                Positioned(left: 12, top: top + 8, child: _RoundButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).maybePop())),
                Positioned(
                  right: 12,
                  top: top + 8,
                  child: _RoundButton(icon: saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded, color: saved ? kOrange : null, onTap: () => c.toggleSaved(d.id)),
                ),
                if (d.photo) Positioned(right: 14, bottom: 34, child: Pill('売場の写真', color: Colors.black.withValues(alpha: .55), solid: true, icon: Icons.photo_camera_rounded)),
              ]),
            ),
            Transform.translate(
              offset: const Offset(0, -22),
              child: Container(
                decoration: BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Wrap(spacing: 6, runSpacing: 6, children: [
                          Pill(catShort(d.cat), color: catColor(d.cat), icon: catIcon(d.cat)),
                          Pill(statusLabel(d), color: statusColor(d), solid: live),
                          if (!d.isMikiri) const Pill('タイムセール', color: kRed, icon: Icons.bolt_rounded),
                          if (d.extra > 0) const Pill('さらに値下げ', color: kRed, icon: Icons.trending_down_rounded),
                        ]),
                        const SizedBox(height: 10),
                        Text(d.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, height: 1.3)),
                      ]),
                    ),
                    if (d.isMikiri && d.status != 'scheduled') Padding(padding: const EdgeInsets.only(left: 8), child: Sticker(percent: d.percent, size: 82, angle: .12)),
                  ]),
                  const SizedBox(height: 8),
                  PriceLine(d: d, big: true),
                  if (d.isMikiri) Text('通常価格より${yen(d.price - d.sale)}おトク', style: const TextStyle(color: kRed, fontWeight: FontWeight.w800, fontSize: 13)),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(
                      child: _Stat(
                        icon: Icons.schedule_rounded,
                        label: d.status == 'scheduled' ? '${hm(d.startAt)}から' : '${hm(d.endAt)}まで',
                        value: d.status == 'scheduled' ? 'まもなく' : (live ? shortLeft(s, d) : statusLabel(d)),
                        color: urgent ? kRed : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: d.isMikiri
                          ? _Stat(icon: Icons.inventory_2_rounded, label: '残り', value: '${d.left} / ${d.qty}点', color: d.left <= 1 ? kRed : null, child: StockDots(left: d.left, qty: d.qty, size: 8))
                          : _Stat(icon: Icons.all_inclusive_rounded, label: '対象', value: '${catShort(d.cat)}全品'),
                    ),
                  ]),
                  if (live) ...[const SizedBox(height: 12), _ForecastCard(c: c, d: d)] else const SizedBox(height: 12),
                  _ItemInfo(c: c, d: d),
                  const SizedBox(height: 12),
                  Panel(
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StorePage(c: c, id: st.id))),
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      const IconDot(Icons.storefront_rounded, size: 44),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(st.name, style: const TextStyle(fontWeight: FontWeight.w900)),
                          Text('${distLabel(dist)}・徒歩約${walkMin(dist)}分・${storeOpen(s, st) ? '営業中' : '営業時間外'}（〜${minLabel(st.closeMin)}）',
                              style: TextStyle(fontSize: 12, color: mutedColor(context))),
                          if (satisfaction(st) != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Row(children: [
                                const Icon(Icons.thumb_up_alt_rounded, size: 13, color: kGreen),
                                const SizedBox(width: 4),
                                Text('値下げ品の満足度 ${satisfaction(st)}%（${st.good + st.bad}件）', style: const TextStyle(fontSize: 12, color: kGreen, fontWeight: FontWeight.w800)),
                              ]),
                            ),
                        ]),
                      ),
                      Icon(Icons.chevron_right_rounded, color: mutedColor(context)),
                    ]),
                  ),
                  Text('売場の値引きシールが目印です。キープは1人1点・15分まで。完売したら「行きたい」・キープ・道順を見た方にすぐお知らせします。',
                      style: TextStyle(fontSize: 12, color: mutedColor(context), height: 1.7)),
                ]),
              ),
            ),
          ]),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(color: cardColor(context), border: Border(top: BorderSide(color: lineColor(context)))),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Row(children: [
                  SizedBox(
                    width: 124,
                    child: OutlinedButton.icon(
                      onPressed: () => c.toggleSaved(d.id),
                      icon: Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded, color: saved ? kOrange : null),
                      label: Text(saved ? '行きたい済' : '行きたい'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        c.setHeading(d.id, true);
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => RoutePage(c: c, storeId: st.id)));
                      },
                      icon: const Icon(Icons.directions_walk_rounded),
                      label: Text('道順（徒歩${walkMin(dist)}分）'),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 商品の情報：消費期限・特定原材料・価格の約束（利用者の要望より）
class _ItemInfo extends StatelessWidget {
  const _ItemInfo({required this.c, required this.d});
  final AppController c;
  final Deal d;
  @override
  Widget build(BuildContext context) {
    final hit = allergyHit(c.meM, d);
    final food = ['惣菜・弁当', '生鮮', 'パン・日配'].contains(d.cat);
    return Panel(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.fact_check_rounded, size: 18, color: kGreen),
          const SizedBox(width: 6),
          const Text('商品の情報', style: TextStyle(fontWeight: FontWeight.w900)),
          const Spacer(),
          if (d.expiry.isNotEmpty) Pill(d.expiry.startsWith('使用期限') ? d.expiry : '消費期限 ${d.expiry}', color: kOrange, icon: Icons.event_rounded),
        ]),
        if (hit.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: kRed.withValues(alpha: .1), borderRadius: BorderRadius.circular(12), border: Border.all(color: kRed.withValues(alpha: .4))),
            child: Row(children: [
              const Icon(Icons.warning_amber_rounded, color: kRed, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text('避けたい原材料（${hit.join('・')}）が含まれています', style: const TextStyle(color: kRed, fontWeight: FontWeight.w800, fontSize: 13))),
            ]),
          ),
        ],
        if (food) ...[
          const SizedBox(height: 10),
          Text('特定原材料（7品目）', style: TextStyle(fontSize: 12, color: mutedColor(context), fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            if (d.allergens.isEmpty) const Pill('含まない', color: kGreen, icon: Icons.check_rounded),
            for (final a in d.allergens) Pill(a, color: hit.contains(a) ? kRed : kInk, solid: hit.contains(a)),
          ]),
        ],
        const SizedBox(height: 10),
        for (final t in const ['売場の値引きシールと同じ価格です（アプリだけの価格差なし）', '手数料・予約料はかかりません。レジで会員証を見せるだけ'])
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.verified_rounded, size: 15, color: kGreen),
              const SizedBox(width: 6),
              Expanded(child: Text(t, style: const TextStyle(fontSize: 12.5, height: 1.5))),
            ]),
          ),
      ]),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap, this.color});
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: .92),
      shape: const CircleBorder(),
      elevation: 2,
      shadowColor: Colors.black26,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: 42, height: 42, child: Icon(icon, color: color ?? kInk, size: 22)),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label, required this.value, this.color, this.child});
  final IconData icon;
  final String label;
  final String value;
  final Color? color;
  final Widget? child;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(color: cardColor(context), borderRadius: BorderRadius.circular(18), boxShadow: softShadow(context)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 15, color: mutedColor(context)),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 11.5, color: mutedColor(context), fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color, fontFeatures: const [FontFeature.tabularFigures()])),
        ),
        if (child != null) ...[const SizedBox(height: 6), child!],
      ]),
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
    final icon = {'ok': Icons.check_circle_rounded, 'tight': Icons.error_rounded, 'no': Icons.cancel_rounded, 'kept': Icons.lock_clock_rounded}[f.verdict] ?? Icons.check_circle_rounded;
    Keep? mine;
    for (final k in d.keeps) {
      if (k.memberId == s.meId) mine = k;
    }
    final st = storeById(s, d.storeId);
    final canKeep = d.isMikiri && ((m.loc && distTo(m, st) <= m.distance) || m.fav.contains(st.id) || onCommute(s, m, st));
    return Panel(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('間に合い予報', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
            decoration: BoxDecoration(color: col.withValues(alpha: .12), borderRadius: BorderRadius.circular(99)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, color: col, size: 16),
              const SizedBox(width: 4),
              Text(f.label, style: TextStyle(fontWeight: FontWeight.w900, color: col, fontSize: 12.5)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          _TimelineEnd(icon: Icons.person_pin_circle_rounded, label: '今', sub: hm(s.now), color: kBlue),
          Expanded(
            child: Column(children: [
              Text('徒歩${walkMin(distTo(m, st))}分', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: mutedColor(context))),
              const SizedBox(height: 4),
              Container(height: 3, decoration: BoxDecoration(gradient: LinearGradient(colors: [kBlue, col]), borderRadius: BorderRadius.circular(9))),
              const SizedBox(height: 4),
              Text(f.ahead > 0 ? '先に着きそうな人 ${f.ahead}人' : '先に着きそうな人はいません', style: TextStyle(fontSize: 11, color: mutedColor(context))),
            ]),
          ),
          _TimelineEnd(icon: Icons.storefront_rounded, label: '到着', sub: hm(f.arrival), color: col),
        ]),
        if (d.isMikiri) ...[
          const SizedBox(height: 14),
          if (mine != null)
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
              decoration: BoxDecoration(color: kBlue.withValues(alpha: .1), borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                const Icon(Icons.lock_clock_rounded, color: kBlue),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('キープ中・あと${((mine.until - s.now) / 60000).ceil()}分', style: const TextStyle(fontWeight: FontWeight.w900, color: kBlue)),
                    Text('${hm(mine.until)}までにレジで会員証をご提示ください', style: TextStyle(fontSize: 12, color: mutedColor(context))),
                  ]),
                ),
                TextButton(onPressed: () => c.cancelKeep(d), child: const Text('取り消す')),
              ]),
            )
          else
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: kBlue),
                onPressed: canKeep && d.left > 0 ? () => c.keepDeal(d) : null,
                icon: const Icon(Icons.lock_clock_rounded),
                label: Text(!canKeep ? 'キープは受け取る距離内・お気に入り店舗のみ' : (d.left > 0 ? '$kKeepMin分キープする（1点）' : '残りがないためキープできません')),
              ),
            ),
        ],
      ]),
    );
  }
}

class _TimelineEnd extends StatelessWidget {
  const _TimelineEnd({required this.icon, required this.label, required this.sub, required this.color});
  final IconData icon;
  final String label;
  final String sub;
  final Color color;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      child: Column(children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(color: color.withValues(alpha: .14), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(height: 3),
        Text(label, style: TextStyle(fontSize: 10.5, color: mutedColor(context), fontWeight: FontWeight.w700)),
        Text(sub, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, fontFeatures: [FontFeature.tabularFigures()])),
      ]),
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
          body: ListView(padding: const EdgeInsets.fromLTRB(18, 6, 18, 24), children: [
            Container(
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), boxShadow: softShadow(context)),
              child: TownMap(s: s, routeTo: here ? null : st.id, focusStore: st.id),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: Metric('距離', distLabel(dist), icon: Icons.straighten_rounded)),
              const SizedBox(width: 8),
              Expanded(child: Metric('徒歩', '約${walkMin(dist)}分', icon: Icons.directions_walk_rounded)),
              const SizedBox(width: 8),
              Expanded(child: Metric('到着予定', hm(s.now + walkMin(dist) * 60000), icon: Icons.flag_rounded)),
            ]),
            const SizedBox(height: 14),
            if (here)
              Panel(
                color: kGreen.withValues(alpha: .12),
                child: const Row(children: [
                  Icon(Icons.check_circle_rounded, color: kGreen, size: 28),
                  SizedBox(width: 10),
                  Expanded(child: Text('お店に着きました。\nレジで会員証をご提示ください', style: TextStyle(fontWeight: FontWeight.w900, height: 1.5))),
                ]),
              )
            else
              FilledButton.icon(
                onPressed: () {
                  c.arriveAt(st.id);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('お店に到着しました（位置を移動）')));
                },
                icon: const Icon(Icons.flag_rounded),
                label: const Text('お店に着いた（位置をお店に移動）'),
              ),
            const SizedBox(height: 10),
            Text('※モックのため、実際の地図アプリ・GPSは使いません。「お店に着いた」で現在地がお店の入口に移動し、入店（ジオフェンス）が記録されます。',
                style: TextStyle(fontSize: 12, color: mutedColor(context), height: 1.7)),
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
    return ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 28), children: [
      const Text('お店の地図', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
      const SizedBox(height: 4),
      Text('青い円は受け取る距離（${distLabel(m.distance.toDouble())}）。赤い数字は値下げ中の件数です', style: TextStyle(fontSize: 12.5, color: mutedColor(context))),
      const SizedBox(height: 12),
      Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), boxShadow: softShadow(context)),
        child: TownMap(s: s, onTapStore: (st) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StorePage(c: c, id: st.id)))),
      ),
      const SectionTitle('近い順'),
      for (final st in stores) StoreRow(c: c, st: st),
    ]);
  }
}

class StoreRow extends StatelessWidget {
  const StoreRow({super.key, required this.c, required this.st});
  final AppController c;
  final Store st;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final m = c.meM;
    final live = s.deals.where((d) => d.storeId == st.id && d.live).length;
    final open = storeOpen(s, st);
    return Panel(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StorePage(c: c, id: st.id))),
      child: Row(children: [
        const IconDot(Icons.storefront_rounded, size: 46),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(child: Text(st.name.replaceFirst('$kBrand ', ''), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15))),
              if (m.fav.contains(st.id)) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.star_rounded, color: kOrange, size: 18)),
            ]),
            Text('${distLabel(distTo(m, st))}・徒歩${walkMin(distTo(m, st))}分・${open ? '営業中' : '営業時間外'}', style: TextStyle(fontSize: 12, color: mutedColor(context))),
          ]),
        ),
        if (live > 0) Pill('値下げ $live件', color: kRed, solid: true),
      ]),
    );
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
        final open = storeOpen(s, st);
        return Scaffold(
          appBar: AppBar(title: const Text('店舗情報')),
          body: ListView(padding: const EdgeInsets.fromLTRB(18, 6, 18, 28), children: [
            Text(st.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, children: [
              Pill(open ? '営業中' : '営業時間外', color: open ? kGreen : Colors.grey, solid: open),
              Pill(distLabel(distTo(c.meM, st)), color: kBlue, icon: Icons.near_me_rounded),
              if (deals.isNotEmpty) Pill('値下げ ${deals.length}件', color: kRed),
            ]),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), boxShadow: softShadow(context)),
              child: TownMap(s: s, focusStore: st.id),
            ),
            const SizedBox(height: 14),
            Panel(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(children: [
                ListTile(leading: const IconDot(Icons.schedule_rounded), title: Text('${minLabel(st.openMin)}〜${minLabel(st.closeMin)}', style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: const Text('営業時間')),
                ListTile(leading: const IconDot(Icons.place_rounded), title: Text(st.address, style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: const Text('住所')),
                ListTile(
                  leading: const IconDot(Icons.call_rounded),
                  title: Text(st.phone, style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: const Text('電話（モックのため発信しません）'),
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${st.phone} に発信します（モック）'))),
                ),
              ]),
            ),
            Panel(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('値下げが多い時間帯', style: TextStyle(fontWeight: FontWeight.w900)),
                Text('過去14日間の値下げ登録数。この時間に寄るとお得に出会いやすい', style: TextStyle(fontSize: 12, color: mutedColor(context))),
                const SizedBox(height: 10),
                PeakChart(st: st, nowHour: DateTime.fromMillisecondsSinceEpoch(s.now).hour),
              ]),
            ),
            if (satisfaction(st) != null)
              Panel(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Text('値下げ品の満足度', style: TextStyle(fontWeight: FontWeight.w900)),
                    const Spacer(),
                    Text('${satisfaction(st)}%', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: kGreen)),
                    Text('（${st.good + st.bad}件）', style: TextStyle(fontSize: 12, color: mutedColor(context))),
                  ]),
                  const SizedBox(height: 8),
                  for (final v in st.voices.take(3))
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(children: [
                        Icon(Icons.format_quote_rounded, size: 15, color: mutedColor(context)),
                        const SizedBox(width: 4),
                        Expanded(child: Text(v, style: const TextStyle(fontSize: 12.5))),
                      ]),
                    ),
                ]),
              ),
            SizedBox(
              width: double.infinity,
              child: fav
                  ? OutlinedButton.icon(onPressed: () => c.toggleFav(st.id), icon: const Icon(Icons.star_rounded, color: kOrange), label: const Text('お気に入り店舗（登録済み）'))
                  : FilledButton.icon(onPressed: () => c.toggleFav(st.id), icon: const Icon(Icons.star_border_rounded), label: const Text('お気に入り店舗に登録')),
            ),
            SectionTitle('このお店の値下げ', trailing: Text('${deals.length}件', style: TextStyle(color: mutedColor(context), fontWeight: FontWeight.w800))),
            if (deals.isEmpty) const Empty(icon: Icons.local_offer_outlined, text: '現在、値下げはありません'),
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
    final list = myNotices(s);
    final got = recvToday(s, c.meM);
    return ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 28), children: [
      Row(children: [
        const Expanded(child: Text('お知らせ', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900))),
        TextButton(onPressed: list.any((n) => !n.read) ? c.readAll : null, child: const Text('すべて既読')),
      ]),
      Row(children: [
        Text('今日の受信', style: TextStyle(fontSize: 12.5, color: mutedColor(context), fontWeight: FontWeight.w700)),
        const SizedBox(width: 8),
        for (var i = 0; i < s.rules.memberDailyCap; i++)
          Container(
            width: 18,
            height: 6,
            margin: const EdgeInsets.only(right: 3),
            decoration: BoxDecoration(color: i < got ? kGreen : lineColor(context), borderRadius: BorderRadius.circular(9)),
          ),
        const SizedBox(width: 4),
        Text('$got / ${s.rules.memberDailyCap}通', style: TextStyle(fontSize: 12.5, color: mutedColor(context), fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 12),
      if (list.isEmpty) const Empty(icon: Icons.notifications_none_rounded, text: 'まだお知らせはありません。\n近くで値下げが始まると届きます。'),
      for (final n in list) _NoticeRow(c: c, n: n),
    ]);
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({required this.c, required this.n});
  final AppController c;
  final Notice n;
  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color col) = switch (n.kind) {
      'geo' => (Icons.near_me_rounded, kBlue),
      'soldout' => (Icons.remove_shopping_cart_rounded, Colors.grey),
      'again' || 'auto' => (Icons.trending_down_rounded, kRed),
      _ => (Icons.local_offer_rounded, kRed),
    };
    return Panel(
      padding: const EdgeInsets.all(14),
      onTap: () {
        c.readNotice(n);
        if (n.kind == 'geo') {
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => StorePage(c: c, id: n.storeId)));
        } else {
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => DealPage(c: c, id: n.dealId)));
        }
      },
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        IconDot(icon, color: col, size: 42),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(n.title, style: TextStyle(fontWeight: n.read ? FontWeight.w700 : FontWeight.w900, fontSize: 14))),
              if (!n.read) Container(width: 9, height: 9, decoration: const BoxDecoration(color: kRed, shape: BoxShape.circle)),
            ]),
            const SizedBox(height: 2),
            Text(n.body, style: TextStyle(fontSize: 12.5, height: 1.5, color: n.read ? mutedColor(context) : null)),
            const SizedBox(height: 4),
            Text('${dateLabel(n.at)} ${hm(n.at)}', style: TextStyle(fontSize: 11, color: mutedColor(context))),
          ]),
        ),
      ]),
    );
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
    final rescued = s.me.purchases.fold<int>(0, (a, p) => a + (p.price > 0 ? p.qty : 0));
    final no = '0000 0001 ${m.id.substring(1).padLeft(4, '2')}';
    return ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 28), children: [
      const Text('会員証', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
      const SizedBox(height: 12),
      AspectRatio(
        aspectRatio: 1.58,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF15A673), kGreenDeep]),
            boxShadow: [BoxShadow(color: kGreen.withValues(alpha: .35), blurRadius: 26, offset: const Offset(0, 12))],
          ),
          child: Stack(children: [
            Positioned(right: -70, top: -90, width: 260, height: 260, child: CustomPaint(painter: RingsPainter())),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const AppLogo(size: 30),
                  const SizedBox(width: 8),
                  const Text(kBrand, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
                  const Spacer(),
                  Text('MEMBER', style: TextStyle(color: Colors.white.withValues(alpha: .7), fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 11)),
                ]),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: Column(children: [
                    FakeBarcode(code: no, height: 44),
                    const SizedBox(height: 4),
                    Text(no, style: const TextStyle(color: Colors.black, letterSpacing: 3, fontWeight: FontWeight.w800, fontSize: 12.5)),
                  ]),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Text(m.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                  const Spacer(),
                  const Text('お会計時にご提示ください', style: TextStyle(color: Colors.white70, fontSize: 11)),
                ]),
              ]),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: Metric('値下げでおトクに', yen(saving), color: kRed, icon: Icons.savings_rounded)),
        const SizedBox(width: 10),
        Expanded(child: Metric('値下げ品の購入', '${s.me.purchases.length}回', icon: Icons.shopping_bag_rounded)),
      ]),
      const SizedBox(height: 12),
      _RescueCard(count: rescued),
      const SectionTitle('購入履歴'),
      if (s.me.purchases.isEmpty) const Empty(icon: Icons.receipt_long_rounded, text: 'まだ購入はありません'),
      for (final p in s.me.purchases)
        Panel(
          padding: const EdgeInsets.all(14),
          child: Column(children: [Row(children: [
            const IconDot(Icons.receipt_rounded),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name, style: const TextStyle(fontWeight: FontWeight.w900)),
                Text('${storeById(s, p.storeId).name.replaceFirst('$kBrand ', '')}・${dateLabel(p.at)} ${hm(p.at)}', style: TextStyle(fontSize: 12, color: mutedColor(context))),
              ]),
            ),
            if (p.price > 0)
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(yen(p.sale * p.qty), style: const TextStyle(fontWeight: FontWeight.w900)),
                Text('${yen((p.price - p.sale) * p.qty)}おトク', style: const TextStyle(fontSize: 11.5, color: kRed, fontWeight: FontWeight.w800)),
              ])
            else
              Text('×${p.qty}', style: const TextStyle(fontWeight: FontWeight.w900)),
          ]), _RateRow(c: c, p: p)]),
        ),
    ]);
  }
}

/// 購入後のひとこと評価（品質への不安に応える）
class _RateRow extends StatelessWidget {
  const _RateRow({required this.c, required this.p});
  final AppController c;
  final Purchase p;
  static const goodTags = ['おいしかった', '表示どおり', '量が多い'];
  static const badTags = ['鮮度がいまいち', '表示と違った', '硬かった'];
  @override
  Widget build(BuildContext context) {
    if (p.rating != 0) {
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(children: [
          Icon(p.rating == 1 ? Icons.thumb_up_alt_rounded : Icons.thumb_down_alt_rounded, size: 15, color: p.rating == 1 ? kGreen : kRed),
          const SizedBox(width: 6),
          Expanded(child: Text('評価済み${p.tags.isEmpty ? '' : '：${p.tags.join('・')}'}', style: TextStyle(fontSize: 12, color: mutedColor(context)))),
        ]),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(children: [
        Expanded(child: Text('品質はいかがでしたか？', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: mutedColor(context)))),
        _rb(context, 1, Icons.thumb_up_alt_rounded, kGreen, '満足'),
        const SizedBox(width: 6),
        _rb(context, -1, Icons.thumb_down_alt_rounded, kRed, '不満'),
      ]),
    );
  }

  Widget _rb(BuildContext context, int r, IconData icon, Color color, String label) => OutlinedButton.icon(
        style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: color, side: BorderSide(color: color.withValues(alpha: .5))),
        onPressed: () async {
          final chosen = <String>{};
          final ok = await showModalBottomSheet<bool>(
            context: context,
            builder: (ctx) => StatefulBuilder(
              builder: (ctx, set) => SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${p.name}：$label', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                    const SizedBox(height: 4),
                    Text('当てはまるものを選んでください（お店に届きます）', style: TextStyle(fontSize: 12, color: mutedColor(ctx))),
                    const SizedBox(height: 12),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final t in r == 1 ? goodTags : badTags)
                        FilterChip(label: Text(t), selected: chosen.contains(t), onSelected: (v) => set(() => v ? chosen.add(t) : chosen.remove(t))),
                    ]),
                    const SizedBox(height: 16),
                    SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('送信する'))),
                  ]),
                ),
              ),
            ),
          );
          if (ok == true) c.rate(p, r, chosen.toList());
        },
        icon: Icon(icon, size: 16),
        label: Text(label),
      );
}

/// フードロス削減の見える化（救った食品とバッジ）
class _RescueCard extends StatelessWidget {
  const _RescueCard({required this.count});
  final int count;
  @override
  Widget build(BuildContext context) {
    const levels = [(1, 'はじめの一歩'), (5, 'もったいない\nハンター'), (10, 'フードレスキュー\n名人')];
    final next = levels.firstWhere((l) => l.$1 > count, orElse: () => (0, ''));
    final goal = next.$1 == 0 ? count : next.$1;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const IconDot(Icons.eco_rounded),
          const SizedBox(width: 10),
          const Expanded(child: Text('あなたが救った食品', style: TextStyle(fontWeight: FontWeight.w900))),
          Text('$count', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: kGreen, height: 1)),
          const Text(' 点', style: TextStyle(fontWeight: FontWeight.w900, color: kGreen)),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(value: goal == 0 ? 0 : count / goal, minHeight: 8, color: kGreen, backgroundColor: kGreen.withValues(alpha: .12)),
        ),
        const SizedBox(height: 6),
        Text(next.$1 == 0 ? 'すべてのバッジを獲得しました' : 'あと${next.$1 - count}点で「${next.$2.replaceAll('\n', '')}」バッジ', style: TextStyle(fontSize: 12, color: mutedColor(context))),
        const SizedBox(height: 12),
        Row(children: [
          for (final l in levels)
            Expanded(
              child: Opacity(
                opacity: count >= l.$1 ? 1 : .35,
                child: Column(children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: count >= l.$1 ? const LinearGradient(colors: [kTag, kOrange]) : null,
                      color: count >= l.$1 ? null : softColor(context),
                    ),
                    child: Icon(Icons.workspace_premium_rounded, color: count >= l.$1 ? Colors.white : mutedColor(context), size: 28),
                  ),
                  const SizedBox(height: 4),
                  Text(l.$2, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, height: 1.3)),
                ]),
              ),
            ),
        ]),
      ]),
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
    Widget group(List<Widget> children) => Panel(padding: const EdgeInsets.symmetric(vertical: 4), child: Column(children: children));
    return ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 28), children: [
      Row(children: [
        CircleAvatar(
          radius: 26,
          backgroundColor: kGreen.withValues(alpha: .15),
          child: Text(m.name.characters.last, style: const TextStyle(color: kGreen, fontWeight: FontWeight.w900, fontSize: 20)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(m.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            Text('$kBrand 会員', style: TextStyle(fontSize: 12.5, color: mutedColor(context))),
          ]),
        ),
      ]),
      const SectionTitle('通知と位置情報'),
      group([
        SwitchListTile(
          secondary: const IconDot(Icons.notifications_rounded),
          value: m.notif,
          onChanged: (v) async {
            if (v) {
              final r = await osDialog(context, title: '通知をオンにしますか？', body: '「設定」アプリの通知を許可します（モック）', yes: '許可', no: 'キャンセル');
              if (r == true) c.updatePrefs(notif: true);
            } else {
              c.updatePrefs(notif: false);
            }
          },
          title: const Text('値下げの通知', style: TextStyle(fontWeight: FontWeight.w800)),
          subtitle: const Text('近くで値下げが始まったらお知らせ'),
        ),
        SwitchListTile(
          secondary: const IconDot(Icons.near_me_rounded, color: kBlue),
          value: m.loc,
          onChanged: (v) async {
            if (v) {
              final r = await osDialog(context, title: '位置情報をオンにしますか？', body: '「設定」アプリで位置情報を許可します（モック）', yes: 'アプリの使用中は許可', no: 'キャンセル');
              if (r == true) c.updatePrefs(loc: true);
            } else {
              c.updatePrefs(loc: false);
            }
          },
          title: const Text('位置情報', style: TextStyle(fontWeight: FontWeight.w800)),
          subtitle: const Text('オフにすると、お気に入り店舗の値下げだけ届きます'),
        ),
      ]),
      const SectionTitle('受け取る距離'),
      DistancePicker(value: m.distance, onChanged: (v) => c.updatePrefs(distance: v)),
      const SectionTitle('ほしいものアラート', sub: '登録した言葉を含む商品が値下げされたら、カテゴリの設定に関係なくお知らせ'),
      _WatchEditor(c: c),
      const SectionTitle('避けたい原材料', sub: '含む値下げは通知しません。商品ページにも注意を表示'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final a in kAllergens)
          FilterChip(
            label: Text(a),
            selected: m.avoid.contains(a),
            selectedColor: kRed.withValues(alpha: .15),
            checkmarkColor: kRed,
            onSelected: (_) => c.toggleAvoid(a),
          ),
      ]),
      const SectionTitle('帰り道モード', sub: '会社 → 自宅の道沿いのお店も、帰る時間帯だけお知らせ'),
      Panel(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SwitchListTile(
            secondary: const IconDot(Icons.route_rounded, color: kOrange),
            value: m.commute,
            onChanged: c.setCommute,
            title: const Text('帰り道のお店も受け取る', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text('道から${kRouteWidth}m以内のお店'),
          ),
          if (m.commute)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Text('帰る時間帯', style: TextStyle(fontWeight: FontWeight.w800)),
                  const Spacer(),
                  DropdownButton<int>(
                    value: times.contains(m.commFrom) ? m.commFrom : 17 * 60,
                    underline: const SizedBox.shrink(),
                    items: [for (final t in times) DropdownMenuItem(value: t, child: Text(minLabel(t)))],
                    onChanged: (v) => c.setCommuteTime(v ?? m.commFrom, m.commTo),
                  ),
                  const Text(' 〜 '),
                  DropdownButton<int>(
                    value: times.contains(m.commTo) ? m.commTo : 20 * 60,
                    underline: const SizedBox.shrink(),
                    items: [for (final t in times) DropdownMenuItem(value: t, child: Text(minLabel(t)))],
                    onChanged: (v) => c.setCommuteTime(m.commFrom, v ?? m.commTo),
                  ),
                ]),
                const SizedBox(height: 6),
                TownMap(s: s, showCommute: true),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final st in s.stores.where((st) => segDist(st.x, st.y, m.ox, m.oy, m.hx, m.hy) <= kRouteWidth))
                    Pill(st.name.replaceFirst('$kBrand ', ''), color: kOrange, icon: Icons.storefront_rounded),
                ]),
              ]),
            ),
        ]),
      ),
      const SectionTitle('好きなカテゴリ'),
      CatGrid(
        selected: m.cats,
        onTap: (cat) {
          final next = [...m.cats];
          if (next.contains(cat)) {
            next.remove(cat);
          } else {
            next.add(cat);
          }
          if (next.isEmpty) {
            c.say('カテゴリは1つ以上選んでください');
            return;
          }
          c.updatePrefs(cats: next);
        },
      ),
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
      const SectionTitle('お気に入り店舗', sub: '距離に関係なく値下げを受け取る'),
      for (final st in s.stores.where((x) => x.listed))
        SelectRow(
          on: m.fav.contains(st.id),
          title: st.name.replaceFirst('$kBrand ', ''),
          sub: '${minLabel(st.openMin)}〜${minLabel(st.closeMin)}・${distLabel(distTo(m, st))}',
          onTap: () => c.toggleFav(st.id),
        ),
      const SectionTitle('その他'),
      group([
        ListTile(
          leading: const IconDot(Icons.storefront_rounded),
          title: const Text('店舗一覧', style: TextStyle(fontWeight: FontWeight.w800)),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => Scaffold(
                    appBar: AppBar(title: const Text('店舗一覧')),
                    body: ListView(padding: const EdgeInsets.all(18), children: [for (final st in s.stores.where((x) => x.listed)) StoreRow(c: c, st: st)]),
                  ))),
        ),
        const ListTile(
          leading: IconDot(Icons.description_rounded, color: Colors.grey),
          title: Text('利用規約・プライバシーポリシー', style: TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text('2026年12月版'),
        ),
        ListTile(
          leading: const IconDot(Icons.logout_rounded, color: kRed),
          title: const Text('ログアウト', style: TextStyle(fontWeight: FontWeight.w800, color: kRed)),
          onTap: c.logout,
        ),
      ]),
      const SizedBox(height: 8),
      Center(child: Text('$kAppName  ver 0.9.0', style: TextStyle(fontSize: 12, color: mutedColor(context)))),
    ]);
  }
}

class _WatchEditor extends StatefulWidget {
  const _WatchEditor({required this.c});
  final AppController c;
  @override
  State<_WatchEditor> createState() => _WatchEditorState();
}

class _WatchEditorState extends State<_WatchEditor> {
  final _t = TextEditingController();
  static const ideas = ['唐揚げ', '寿司', '食パン', '牛乳', 'ヨーグルト', '刺身'];
  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  void _add(String v) {
    widget.c.addWatch(v);
    _t.clear();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.c.meM;
    return Panel(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: TextField(
              controller: _t,
              decoration: const InputDecoration(hintText: '例：唐揚げ', isDense: true, prefixIcon: Icon(Icons.search_rounded)),
              onSubmitted: _add,
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(onPressed: () => _add(_t.text), child: const Text('追加')),
        ]),
        const SizedBox(height: 10),
        if (m.watch.isEmpty) Text('まだ登録がありません', style: TextStyle(fontSize: 12.5, color: mutedColor(context))),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final w in m.watch) InputChip(avatar: const Icon(Icons.notifications_active_rounded, size: 16, color: kOrange), label: Text(w), onDeleted: () => widget.c.removeWatch(w)),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final w in ideas.where((x) => !m.watch.contains(x)).take(4))
            ActionChip(label: Text('+ $w', style: const TextStyle(fontSize: 12)), visualDensity: VisualDensity.compact, onPressed: () => _add(w)),
        ]),
      ]),
    );
  }
}

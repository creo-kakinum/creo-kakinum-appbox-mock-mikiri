import 'dart:async';

import 'package:flutter/material.dart';

import '../controller.dart';
import '../engine.dart';
import '../env.dart';
import '../models.dart';
import '../seed.dart';
import 'common.dart';
import 'customer.dart';
import 'hq.dart';
import 'panel.dart';
import 'staff.dart';

/// 起動時のスプラッシュ画面
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.c});
  final AppController c;
  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();
  bool done = false;
  Timer? t;

  @override
  void initState() {
    super.initState();
    t = Timer(const Duration(milliseconds: 2000), () {
      if (mounted) setState(() => done = true);
    });
  }

  @override
  void dispose() {
    t?.cancel();
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      child: done ? Shell(key: const ValueKey('shell'), c: widget.c) : _splash(),
    );
  }

  Widget _splash() {
    final logo = CurvedAnimation(parent: a, curve: const Interval(0, .6, curve: Curves.elasticOut));
    final text = CurvedAnimation(parent: a, curve: const Interval(.35, 1, curve: Curves.easeOut));
    return Scaffold(
      key: const ValueKey('splash'),
      backgroundColor: kGreen,
      body: Stack(children: [
        Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ScaleTransition(scale: logo, child: const AppLogo(size: 108)),
            const SizedBox(height: 22),
            FadeTransition(
              opacity: text,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, .4), end: Offset.zero).animate(text),
                child: const Column(children: [
                  Text(kAppName, style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 4)),
                  SizedBox(height: 6),
                  Text('近くのお店の値下げが、いちばんに届く', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          ]),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 40,
          child: FadeTransition(
            opacity: text,
            child: Column(children: [
              const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)),
              const SizedBox(height: 14),
              const Text(kBrand, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
              if (Env.isMock) const Text('モック版（架空データ）', style: TextStyle(color: Colors.white60, fontSize: 11)),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// 全体の枠。モックでは最上部の1行に「モック版・アプリ切替・ユーザー切替・模擬時刻・シナリオ」を集約する
class Shell extends StatefulWidget {
  const Shell({super.key, required this.c});
  final AppController c;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int view = 0;
  Notice? banner;
  Timer? _hide;
  final keys = [GlobalKey<NavigatorState>(), GlobalKey<NavigatorState>()];

  static const target = String.fromEnvironment('APP_TARGET', defaultValue: 'customer');

  @override
  void initState() {
    super.initState();
    widget.c.push.addListener(_onPush);
    widget.c.toast.addListener(_onToast);
  }

  @override
  void dispose() {
    widget.c.push.removeListener(_onPush);
    widget.c.toast.removeListener(_onToast);
    _hide?.cancel();
    super.dispose();
  }

  void _onPush() {
    final n = widget.c.push.value;
    if (n == null || !mounted) return;
    setState(() => banner = n);
    _hide?.cancel();
    _hide = Timer(const Duration(seconds: 7), () {
      if (mounted) setState(() => banner = null);
    });
  }

  void _onToast() {
    final t = widget.c.toast.value;
    if (t == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t), behavior: SnackBarBehavior.floating, duration: const Duration(seconds: 3)));
  }

  void _openBanner() {
    final n = banner;
    if (n == null) return;
    setState(() {
      banner = null;
      view = 0;
    });
    widget.c.readNotice(n);
    final s = widget.c.s;
    if (s.me.setupDone && s.me.loggedIn) {
      Future<void>.delayed(const Duration(milliseconds: 50), () => widget.c.openDeal.value = n.kind == 'geo' ? 'store:${n.storeId}' : n.dealId);
    }
  }

  void _popAll(int i) {
    final nav = keys[i].currentState;
    if (nav != null) nav.popUntil((r) => r.isFirst);
  }

  void _scenario() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .86,
        minChildSize: .4,
        maxChildSize: .96,
        builder: (context, sc) => ScenarioPanel(c: widget.c, controller: sc),
      ),
    );
  }

  Widget _phone(Widget child) {
    return LayoutBuilder(builder: (context, cs) {
      // スマホ（画面の短い辺が600未満）は、横向きでも枠を付けずスマホの見た目のまま全画面で表示
      if (cs.maxWidth < 600 || MediaQuery.sizeOf(context).shortestSide < 600) return child;
      return Center(
        child: Container(
          width: 410,
          margin: const EdgeInsets.symmetric(vertical: 16),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF0D1110),
            borderRadius: BorderRadius.circular(48),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .28), blurRadius: 40, offset: const Offset(0, 18))],
          ),
          child: ClipRRect(borderRadius: BorderRadius.circular(38), child: child),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    Widget body;
    if (!Env.isMock) {
      body = target == 'staff' ? StaffApp(c: c, navKey: keys[1]) : CustomerApp(c: c, navKey: keys[0]);
    } else {
      body = IndexedStack(index: view, children: [
        _phone(CustomerApp(c: c, navKey: keys[0])),
        _phone(StaffApp(c: c, navKey: keys[1])),
        HqApp(c: c),
      ]);
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (view < 2) {
          final nav = keys[view].currentState;
          if (nav != null && nav.canPop()) nav.pop();
        }
      },
      child: Scaffold(
        body: Stack(children: [
          Column(children: [
            if (Env.isMock)
              _MockBar(
                c: c,
                view: view,
                onView: (i) => setState(() => view = i),
                onUser: (i) => _popAll(i),
                onScenario: _scenario,
              ),
            Expanded(child: Env.isMock ? MediaQuery.removePadding(context: context, removeTop: true, child: body) : body),
          ]),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 360),
            curve: Curves.easeOutBack,
            left: 10,
            right: 10,
            top: banner == null ? -220 : MediaQuery.of(context).padding.top + 52,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: banner == null
                    ? const SizedBox.shrink()
                    : Dismissible(
                        key: ValueKey(banner!.id),
                        direction: DismissDirection.up,
                        onDismissed: (_) => setState(() => banner = null),
                        child: GestureDetector(onTap: _openBanner, child: _Banner(n: banner!)),
                      ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.n});
  final Notice n;
  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 11, 14, 12),
        decoration: BoxDecoration(
          color: dark ? const Color(0xF2262C2A) : const Color(0xF7FFFFFF),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .22), blurRadius: 30, offset: const Offset(0, 10))],
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const AppLogo(size: 40),
          const SizedBox(width: 11),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(kAppName.toUpperCase(), style: TextStyle(fontSize: 11.5, color: mutedColor(context), fontWeight: FontWeight.w800, letterSpacing: .5)),
                const Spacer(),
                Text('今', style: TextStyle(fontSize: 11.5, color: mutedColor(context))),
              ]),
              const SizedBox(height: 1),
              Text(n.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
              Text(n.body, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, height: 1.4)),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// モック専用の1行（本番ビルドには含まれない）
class _MockBar extends StatelessWidget {
  const _MockBar({required this.c, required this.view, required this.onView, required this.onUser, required this.onScenario});
  final AppController c;
  final int view;
  final ValueChanged<int> onView;
  final ValueChanged<int> onUser;
  final VoidCallback onScenario;

  static const apps = [('お客さま', Icons.smartphone_rounded, 'お客さまアプリ'), ('店員', Icons.qr_code_scanner_rounded, '店員アプリ'), ('本部', Icons.space_dashboard_rounded, '本部Web')];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final s = c.s;
        String user;
        if (view == 0) {
          user = memberById(s, s.meId).name;
        } else if (view == 1) {
          user = s.staffId.isEmpty ? '未ログイン' : (kStaff[s.staffId] ?? '');
        } else {
          user = s.hqLogged ? '本部 管理者' : '未ログイン';
        }
        return Container(
          color: kInk,
          padding: EdgeInsets.fromLTRB(8, MediaQuery.of(context).padding.top + 5, 4, 5),
          child: SizedBox(
            height: 34,
            child: Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(color: kTag, borderRadius: BorderRadius.circular(6)),
                child: const Text('モック', style: TextStyle(color: kInk, fontWeight: FontWeight.w900, fontSize: 11)),
              ),
              const SizedBox(width: 6),
              // アプリ切替
              PopupMenuButton<int>(
                tooltip: 'アプリを切り替える',
                position: PopupMenuPosition.under,
                onSelected: onView,
                itemBuilder: (_) => [
                  for (var i = 0; i < apps.length; i++)
                    CheckedPopupMenuItem(value: i, checked: view == i, child: Row(children: [Icon(apps[i].$2, size: 18), const SizedBox(width: 8), Text(apps[i].$3)])),
                ],
                child: _BarChip(icon: apps[view].$2, label: apps[view].$1),
              ),
              const SizedBox(width: 6),
              // ユーザー切替
              Expanded(
                child: Align(
                alignment: Alignment.centerLeft,
                child: PopupMenuButton<String>(
                  tooltip: 'ユーザーを切り替える',
                  position: PopupMenuPosition.under,
                  onSelected: (v) {
                    onUser(view);
                    if (view == 0) {
                      c.switchPersona(v);
                    } else if (view == 1) {
                      if (v == '-') {
                        c.staffLogout();
                      } else {
                        c.switchStaff(v);
                      }
                    } else {
                      c.switchHq(v == 'hq');
                    }
                  },
                  itemBuilder: (_) {
                    if (view == 0) {
                      return [
                        for (final pid in kPersonas)
                          CheckedPopupMenuItem(
                            value: pid,
                            checked: s.meId == pid,
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                              Text(memberById(s, pid).name, style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text(kPersonaNote[pid] ?? '', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                            ]),
                          ),
                      ];
                    }
                    if (view == 1) {
                      return [
                        for (final e in kStaff.entries) CheckedPopupMenuItem(value: e.key, checked: s.staffId == e.key, child: Text('${e.key}  ${e.value}')),
                        const PopupMenuDivider(),
                        const PopupMenuItem(value: '-', child: Text('ログアウト（ログイン画面へ）')),
                      ];
                    }
                    return [
                      CheckedPopupMenuItem(value: 'hq', checked: s.hqLogged, child: const Text('本部 管理者（hq@demo.jp）')),
                      const PopupMenuItem(value: '-', child: Text('ログアウト（ログイン画面へ）')),
                    ];
                  },
                  child: _BarChip(icon: Icons.person_rounded, label: user, flexible: true),
                ),
                ),
              ),
              const SizedBox(width: 4),
              // 模擬時刻（タップで速さ・時刻送り）
              PopupMenuButton<String>(
                tooltip: '模擬時刻',
                position: PopupMenuPosition.under,
                onSelected: (v) {
                  if (v.startsWith('x')) {
                    c.setSpeed(double.parse(v.substring(1)));
                  } else {
                    c.advance(int.parse(v));
                  }
                },
                itemBuilder: (_) => [
                  for (final v in [1, 10, 60]) CheckedPopupMenuItem(value: 'x$v', checked: s.speed == v, child: Text(v == 1 ? '等速' : '$v倍速')),
                  const PopupMenuDivider(),
                  for (final m in [10, 30, 60]) PopupMenuItem(value: '$m', child: Text(m == 60 ? '＋1時間' : '＋$m分')),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(hms(s.now), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5, height: 1.1, fontFeatures: [FontFeature.tabularFigures()])),
                    Text(s.speed > 1 ? '×${s.speed.round()}' : '模擬時刻', style: const TextStyle(color: Colors.white54, fontSize: 9.5, height: 1.1)),
                  ]),
                ),
              ),
              IconButton(
                tooltip: 'シナリオ操作',
                visualDensity: VisualDensity.compact,
                onPressed: onScenario,
                icon: const Icon(Icons.tune_rounded, color: Colors.white, size: 22),
              ),
            ]),
          ),
        );
      },
    );
  }
}

class _BarChip extends StatelessWidget {
  const _BarChip({required this.icon, required this.label, this.flexible = false});
  final IconData icon;
  final String label;
  final bool flexible;
  @override
  Widget build(BuildContext context) {
    final text = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5));
    return Container(
      height: 30,
      padding: const EdgeInsets.fromLTRB(8, 0, 4, 0),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .1), borderRadius: BorderRadius.circular(9)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 15, color: Colors.white70),
        const SizedBox(width: 4),
        flexible ? Flexible(child: text) : text,
        const Icon(Icons.expand_more_rounded, size: 16, color: Colors.white54),
      ]),
    );
  }
}

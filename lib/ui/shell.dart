import 'dart:async';

import 'package:flutter/material.dart';

import '../controller.dart';
import '../engine.dart';
import '../env.dart';
import '../models.dart';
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

/// 全体の枠。モックでは「モック版」表示と、お客さまアプリ／店員アプリ／本部Web／操作パネルの切替を持つ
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
      // 少し待ってからお客さまアプリで詳細を開く
      Future<void>.delayed(const Duration(milliseconds: 50), () => widget.c.openDeal.value = n.dealId);
    }
  }

  Widget _phone(Widget child) {
    return LayoutBuilder(builder: (context, cs) {
      if (cs.maxWidth < 600) return child;
      return Center(
        child: Container(
          width: 430,
          margin: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Theme.of(context).dividerColor, width: 2),
          ),
          clipBehavior: Clip.antiAlias,
          child: child,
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
        ScenarioPanel(c: c),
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
          SafeArea(
            bottom: false,
            child: Column(children: [
              if (Env.isMock) _MockBar(c: c),
              if (Env.isMock) _ModeTabs(index: view, unread: c, onChanged: (i) => setState(() => view = i)),
              Expanded(child: body),
            ]),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            left: 10,
            right: 10,
            top: banner == null ? -200 : MediaQuery.of(context).padding.top + 6,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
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
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark ? const Color(0xF22A2F2D) : const Color(0xF7FFFFFF),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .25), blurRadius: 24, offset: const Offset(0, 8))],
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const AppLogo(size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Text(kAppName, style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w700)),
                const Spacer(),
                Text(hm(n.at), style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ]),
              Text(n.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
              Text(n.body, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _MockBar extends StatelessWidget {
  const _MockBar({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Container(
        width: double.infinity,
        color: kInk,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: kGreen, borderRadius: BorderRadius.circular(6)),
            child: const Text('モック版', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11)),
          ),
          const SizedBox(width: 8),
          const Expanded(child: Text('架空データのみ・実際の通知/位置情報は使いません', style: TextStyle(color: Colors.white70, fontSize: 11), overflow: TextOverflow.ellipsis)),
          Text('${hms(c.s.now)}${c.s.speed > 1 ? ' ×${c.s.speed.round()}' : ''}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
        ]),
      ),
    );
  }
}

class _ModeTabs extends StatelessWidget {
  const _ModeTabs({required this.index, required this.onChanged, required this.unread});
  final int index;
  final ValueChanged<int> onChanged;
  final AppController unread;
  @override
  Widget build(BuildContext context) {
    const labels = [('お客さま', Icons.smartphone), ('店員', Icons.qr_code_scanner), ('本部', Icons.dashboard), ('操作', Icons.tune)];
    return Container(
      color: Theme.of(context).colorScheme.surface,
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      child: Row(children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Material(
                color: index == i ? kInk : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onChanged(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(labels[i].$2, size: 16, color: index == i ? Colors.white : Colors.grey),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(labels[i].$1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: index == i ? Colors.white : Colors.grey)),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

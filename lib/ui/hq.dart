import 'package:flutter/material.dart';

import '../controller.dart';
import '../engine.dart';
import '../models.dart';
import '../seed.dart';
import 'common.dart';

/// 本部Web（配信ルール・店舗情報・効果の確認）
class HqApp extends StatefulWidget {
  const HqApp({super.key, required this.c});
  final AppController c;
  @override
  State<HqApp> createState() => _HqAppState();
}

class _HqAppState extends State<HqApp> {
  int tab = 0;
  final id = TextEditingController(text: 'hq@demo.jp');
  final pw = TextEditingController(text: 'demo1234');
  String? err;

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        if (!c.s.hqLogged) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(24), children: [
                Panel(
                  padding: const EdgeInsets.all(26),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const Row(children: [
                      AppLogo(size: 42),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('$kBrand 本部', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                          Text('値下げ通知 管理画面', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 22),
                    TextField(controller: id, decoration: const InputDecoration(labelText: 'メールアドレス', prefixIcon: Icon(Icons.mail_rounded))),
                    const SizedBox(height: 12),
                    TextField(controller: pw, obscureText: true, decoration: const InputDecoration(labelText: 'パスワード', prefixIcon: Icon(Icons.lock_rounded))),
                    if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: const TextStyle(color: kRed, fontWeight: FontWeight.w800))),
                    const SizedBox(height: 18),
                    FilledButton(onPressed: () => setState(() => err = c.hqLogin(id.text, pw.text)), child: const Text('ログイン')),
                  ]),
                ),
              ]),
            ),
          );
        }
        const tabs = ['ダッシュボード', '配信履歴', '会員・エリア', '店舗情報', '配信ルール', '操作ログ'];
        Widget body;
        switch (tab) {
          case 0:
            body = _Dashboard(c: c);
            break;
          case 1:
            body = _History(c: c);
            break;
          case 2:
            body = _Members(c: c);
            break;
          case 3:
            body = _Stores(c: c);
            break;
          case 4:
            body = _RulesView(c: c);
            break;
          default:
            body = _Logs(c: c);
        }
        const icons = [Icons.insights_rounded, Icons.send_rounded, Icons.groups_rounded, Icons.storefront_rounded, Icons.rule_rounded, Icons.receipt_long_rounded];
        return Column(children: [
          Container(
            color: kInk,
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const AppLogo(size: 30),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('$kBrand 本部・値下げ通知', overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.white)),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: Colors.white70),
                  onPressed: c.hqLogout,
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('ログアウト'),
                ),
              ]),
              const SizedBox(height: 8),
              SizedBox(
                height: 44,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  for (var i = 0; i < tabs.length; i++)
                    InkWell(
                      onTap: () => setState(() => tab = i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: tab == i ? kTag : Colors.transparent, width: 3))),
                        child: Row(children: [
                          Icon(icons[i], size: 17, color: tab == i ? Colors.white : Colors.white54),
                          const SizedBox(width: 5),
                          Text(tabs[i], style: TextStyle(color: tab == i ? Colors.white : Colors.white60, fontWeight: FontWeight.w800, fontSize: 13.5)),
                        ]),
                      ),
                    ),
                ]),
              ),
            ]),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1100), child: body),
            ),
          ),
        ]);
      },
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final today = s.deals.where((d) => dayKey(d.createdAt) == dayKey(s.now)).toList();
    final e = effectOf(today);
    final wide = MediaQuery.of(context).size.width > 700;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
      Text('${dateLabel(s.now)} ${hm(s.now)} 時点・全店', style: const TextStyle(color: Colors.grey, fontSize: 12.5)),
      const SizedBox(height: 8),
      GridView.count(
        crossAxisCount: wide ? 4 : 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: wide ? 2.1 : 1.8,
        children: [
          Metric('登録した値下げ', '${e.deals}件', icon: Icons.sell_rounded),
          Metric('配信', '${e.sent}人', sub: '開封率 ${(e.openRate * 100).round()}%', icon: Icons.send_rounded),
          Metric('通知からの来店', '${e.visited}人', sub: '来店率 ${(e.visitRate * 100).round()}%', color: kBlue, icon: Icons.directions_walk_rounded),
          Metric('見切り品の販売', '${e.sold}点', sub: '売上の回収 ${yen(e.recovered)}', color: kGreen, icon: Icons.point_of_sale_rounded),
        ],
      ),
      const SectionTitle('差別化機能の効果'),
      GridView.count(
        crossAxisCount: wide ? 4 : 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: wide ? 2.1 : 1.8,
        children: [
          Metric('廃棄を回避した食品', '${e.saved}点', sub: '値下げで売れた見切り品', color: kGreen, icon: Icons.eco_rounded),
          Metric('送らずに済んだ通知', '${e.notSent}通', sub: '段階配信で完売後は送らない', icon: Icons.notifications_paused_rounded),
          Metric('無駄足を防いだ', '${e.avoided}人', sub: '向かっていた人へ完売通知', color: kBlue, icon: Icons.do_not_step_rounded),
          Metric('キープの利用', '${e.kept}件', sub: '15分の取り置き', icon: Icons.lock_clock_rounded),
        ],
      ),
      const SectionTitle('利用者の要望への対応', sub: '類似アプリの不満（売り切れ後の通知・アレルギー・品質・割引の小ささ）への対策'),
      GridView.count(
        crossAxisCount: wide ? 4 : 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: wide ? 2.1 : 1.8,
        children: [
          Metric('ほしいもので対象に', '${today.fold<int>(0, (a, d) => a + d.funnels.fold<int>(0, (b, f) => b + f.watch))}人', sub: 'カテゴリ外でも登録語で通知', color: kOrange, icon: Icons.notifications_active_rounded),
          Metric('アレルゲンで除外', '${today.fold<int>(0, (a, d) => a + d.funnels.fold<int>(0, (b, f) => b + f.allergy))}人', sub: '避けたい原材料を含む通知を止めた', color: kRed, icon: Icons.health_and_safety_rounded),
          Metric('値下げ品の満足度', '${() {
            final g = s.stores.fold<int>(0, (a, x) => a + x.good);
            final b = s.stores.fold<int>(0, (a, x) => a + x.bad);
            return g + b == 0 ? 0 : (g * 100 / (g + b)).round();
          }()}%', sub: '購入後のひとこと評価（全店）', color: kGreen, icon: Icons.thumb_up_alt_rounded),
          Metric('値引き率の下限', '${s.rules.minPercent}%', sub: '本部ルール', icon: Icons.rule_rounded),
        ],
      ),
      const SectionTitle('店舗別'),
      Card(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columnSpacing: 22,
            columns: const [
              DataColumn(label: Text('店舗')),
              DataColumn(label: Text('登録'), numeric: true),
              DataColumn(label: Text('配信回数'), numeric: true),
              DataColumn(label: Text('配信人数'), numeric: true),
              DataColumn(label: Text('開封率'), numeric: true),
              DataColumn(label: Text('来店'), numeric: true),
              DataColumn(label: Text('販売'), numeric: true),
              DataColumn(label: Text('回収額'), numeric: true),
              DataColumn(label: Text('売れ残り'), numeric: true),
              DataColumn(label: Text('満足度'), numeric: true),
              DataColumn(label: Text('最近の声')),
            ],
            rows: [
              for (final st in s.stores)
                () {
                  final x = effectOf(today.where((d) => d.storeId == st.id));
                  return DataRow(cells: [
                    DataCell(Text(st.name.replaceFirst('$kBrand ', ''))),
                    DataCell(Text('${x.deals}')),
                    DataCell(Text('${storeSentToday(s, st.id)}/${s.rules.storeDailyCap}')),
                    DataCell(Text('${x.sent}')),
                    DataCell(Text('${(x.openRate * 100).round()}%')),
                    DataCell(Text('${x.visited}')),
                    DataCell(Text('${x.sold}')),
                    DataCell(Text(yen(x.recovered))),
                    DataCell(Text('${x.leftover}')),
                    DataCell(Text(satisfaction(st) == null ? '—' : '${satisfaction(st)}%（不満${st.bad}）')),
                    DataCell(Text(st.voices.isEmpty ? '—' : st.voices.first)),
                  ]);
                }(),
            ],
          ),
        ),
      ),
      const SectionTitle('いま掲載中'),
      for (final d in s.deals.where((d) => d.live || d.status == 'scheduled'))
        Card(
          child: ListTile(
            leading: CatThumb(cat: d.cat, photo: d.photo, size: 40),
            title: Text(dealHeadline(d), style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${storeById(s, d.storeId).name.replaceFirst('$kBrand ', '')}・${d.status == 'scheduled' ? '${hm(d.startAt)}開始' : leftLabel(s, d)}・配信${d.sentTo.length}・開封${d.opened}・来店${d.visited}'),
            trailing: Pill(statusLabel(d), color: statusColor(d)),
          ),
        ),
      if (!s.deals.any((d) => d.live || d.status == 'scheduled')) const Text('掲載中の値下げはありません', style: TextStyle(color: Colors.grey)),
      const SectionTitle('運用のポイント'),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Text(
            e.sent == 0
                ? '本日はまだ配信がありません。店員アプリから見切り品を登録すると、ここに効果が集計されます。'
                : '配信1回あたり平均${(e.sent / (e.deals == 0 ? 1 : e.deals)).toStringAsFixed(1)}人に届き、${e.visited}人が来店しました。'
                    '${e.leftover > 0 ? '売れ残り${e.leftover}点は、終了30分前の「さらに値下げ」で再配信すると回収しやすくなります。' : '売れ残りはありません。'}',
            style: const TextStyle(height: 1.7),
          ),
        ),
      ),
    ]);
  }
}

class _History extends StatelessWidget {
  const _History({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final rows = <(Deal, Funnel)>[];
    for (final d in s.deals) {
      for (final f in d.funnels) {
        rows.add((d, f));
      }
    }
    rows.sort((a, b) => b.$2.at.compareTo(a.$2.at));
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
      Text('配信 ${rows.length}回（タップで抽出の内訳）', style: const TextStyle(color: Colors.grey, fontSize: 12.5)),
      const SizedBox(height: 8),
      if (rows.isEmpty) const Text('まだ配信はありません', style: TextStyle(color: Colors.grey)),
      for (final r in rows)
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: (r.$2.blocked.isEmpty ? kGreen : kOrange).withValues(alpha: .12),
              child: Icon(r.$2.blocked.isEmpty ? Icons.send : Icons.block, color: r.$2.blocked.isEmpty ? kGreen : kOrange, size: 20),
            ),
            title: Text(dealHeadline(r.$1), style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${hm(r.$2.at)}・${storeById(s, r.$1.storeId).name.replaceFirst('$kBrand ', '')}・${r.$2.label}・半径${distLabel(r.$1.radius.toDouble())}'),
            trailing: Text(r.$2.blocked.isEmpty ? '${r.$2.sent}人' : '配信なし', style: const TextStyle(fontWeight: FontWeight.w900)),
            onTap: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(dealHeadline(r.$1)),
                content: SizedBox(
                  width: 420,
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${hm(r.$2.at)} ${r.$2.label}', style: const TextStyle(color: Colors.grey)),
                    const SizedBox(height: 10),
                    FunnelView(rows: FunnelView.fromFunnel(r.$2), blocked: r.$2.blocked),
                    Text('近く${r.$2.near}人・帰り道${r.$2.route}人・お気に入り${r.$2.fav}人・位置が古く除外${r.$2.stale}人', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 8),
                    Text('通知文：${r.$1.message}', style: const TextStyle(fontSize: 12.5)),
                  ]),
                ),
                actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('閉じる'))],
              ),
            ),
          ),
        ),
    ]);
  }
}

class _Members extends StatelessWidget {
  const _Members({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final all = s.members;
    final notifOff = all.where((m) => !m.notif).length;
    final locOff = all.where((m) => m.notif && !m.loc).length;
    final stale = all.where((m) => m.notif && m.loc && !locFresh(s, m)).length;
    final ok = all.length - notifOff - locOff - stale;
    Color col(Member m) {
      if (!m.notif) return Colors.grey.withValues(alpha: .35);
      if (!m.loc) return kOrange;
      if (!locFresh(s, m)) return const Color(0xFFB197FC);
      return kGreen;
    }

    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
      Text('会員 ${all.length}人（模擬データ）の配信可能な状態', style: const TextStyle(color: Colors.grey, fontSize: 12.5)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        Pill('配信可能 $ok人', color: kGreen),
        Pill('位置が古い $stale人', color: const Color(0xFF7950F2)),
        Pill('位置情報オフ $locOff人', color: kOrange),
        Pill('通知オフ $notifOff人', color: Colors.grey),
      ]),
      const SizedBox(height: 10),
      TownMap(s: s, showMembers: true, memberColor: col),
      const SectionTitle('興味カテゴリの登録者数'),
      for (final cat in kCats)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            SizedBox(width: 120, child: Text(cat, style: const TextStyle(fontSize: 13))),
            Expanded(
              child: LayoutBuilder(builder: (context, cs) {
                final n = all.where((m) => m.cats.contains(cat)).length;
                return Stack(children: [
                  Container(height: 20, decoration: BoxDecoration(color: Theme.of(context).dividerColor.withValues(alpha: .5), borderRadius: BorderRadius.circular(5))),
                  Container(height: 20, width: cs.maxWidth * n / all.length, decoration: BoxDecoration(color: catColor(cat), borderRadius: BorderRadius.circular(5))),
                  Positioned.fill(child: Align(alignment: Alignment.centerRight, child: Padding(padding: const EdgeInsets.only(right: 6), child: Text('$n人', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800))))),
                ]);
              }),
            ),
          ]),
        ),
      const SectionTitle('お気に入り店舗の登録者数'),
      for (final st in s.stores) ListTile(dense: true, title: Text(st.name), trailing: Text('${all.where((m) => m.fav.contains(st.id)).length}人', style: const TextStyle(fontWeight: FontWeight.w800))),
    ]);
  }
}

class _Stores extends StatelessWidget {
  const _Stores({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final times = [for (var h = 6; h <= 24; h++) h * 60];
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
      const Text('APPBOXの店舗情報。お客さまアプリの店舗情報・地図・ジオフェンスに反映されます', style: TextStyle(color: Colors.grey, fontSize: 12.5)),
      const SizedBox(height: 8),
      for (final st in s.stores)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(st.name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15))),
                const Text('アプリに掲載'),
                Switch(
                  value: st.listed,
                  onChanged: (v) {
                    st.listed = v;
                    c.saveStore(st);
                  },
                ),
              ]),
              Text('${st.address}・${st.phone}', style: const TextStyle(fontSize: 12.5, color: Colors.grey)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: times.contains(st.openMin) ? st.openMin : 9 * 60,
                    items: [for (final t in times) DropdownMenuItem(value: t, child: Text(minLabel(t)))],
                    onChanged: (v) {
                      st.openMin = v ?? st.openMin;
                      c.saveStore(st);
                    },
                    decoration: const InputDecoration(labelText: '開店'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: times.contains(st.closeMin) ? st.closeMin : 21 * 60,
                    items: [for (final t in times) DropdownMenuItem(value: t, child: Text(minLabel(t)))],
                    onChanged: (v) {
                      st.closeMin = v ?? st.closeMin;
                      c.saveStore(st);
                    },
                    decoration: const InputDecoration(labelText: '閉店'),
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                const Text('ジオフェンス半径'),
                Expanded(
                  child: Slider(
                    value: st.radius.toDouble(),
                    min: 200,
                    max: 2000,
                    divisions: 18,
                    label: distLabel(st.radius.toDouble()),
                    onChanged: (v) {
                      st.radius = v.round();
                      c.commit();
                    },
                    onChangeEnd: (_) => c.saveStore(st),
                  ),
                ),
                SizedBox(width: 56, child: Text(distLabel(st.radius.toDouble()), style: const TextStyle(fontWeight: FontWeight.w800))),
              ]),
            ]),
          ),
        ),
      const SizedBox(height: 6),
      TownMap(s: s),
    ]);
  }
}

class _RulesView extends StatefulWidget {
  const _RulesView({required this.c});
  final AppController c;
  @override
  State<_RulesView> createState() => _RulesViewState();
}

class _RulesViewState extends State<_RulesView> {
  late Rules r = Rules.fromJson(widget.c.s.rules.toJson());

  Widget stepper(String label, String help, int value, int min, int max, int step, String unit, void Function(int) set) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(help, style: const TextStyle(fontSize: 12)),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(onPressed: value > min ? () => setState(() => set(value - step)) : null, icon: const Icon(Icons.remove_circle_outline)),
        SizedBox(width: 56, child: Text('$value$unit', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900))),
        IconButton(onPressed: value < max ? () => setState(() => set(value + step)) : null, icon: const Icon(Icons.add_circle_outline)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final times = [for (var h = 0; h <= 24; h++) h * 60];
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
      const Text('通知が多すぎて解除されないよう、全店共通のルールで配信を制御します', style: TextStyle(color: Colors.grey, fontSize: 12.5)),
      Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Column(children: [
            stepper('会員1人あたりの1日の受信上限', '超えた会員には配信しない（アプリ掲載は見られる）', r.memberDailyCap, 1, 10, 1, '通', (v) => r.memberDailyCap = v),
            const Divider(),
            stepper('店舗あたりの1日の配信回数', '超えると登録はできるが配信しない', r.storeDailyCap, 1, 20, 1, '回', (v) => r.storeDailyCap = v),
            const Divider(),
            stepper('位置情報の有効期限', 'これより古い位置の会員は「近く」とみなさない', r.locTtl, 5, 120, 5, '分', (v) => r.locTtl = v),
            const Divider(),
            stepper('値引き率の下限', 'これ未満の値引きは登録できない（「割引が小さい」不満の対策）', r.minPercent, 0, 50, 10, '%', (v) => r.minPercent = v),
            const Divider(),
            stepper('既定の配信範囲', '店員アプリの登録画面の初期値', r.defaultRadius, 300, 2000, 100, 'm', (v) => r.defaultRadius = v),
            const Divider(),
            Row(children: [
              const Expanded(child: Text('配信できる時間帯', style: TextStyle(fontWeight: FontWeight.w700))),
              DropdownButton<int>(
                value: r.sendFrom,
                items: [for (final t in times) DropdownMenuItem(value: t, child: Text(minLabel(t)))],
                onChanged: (v) => setState(() => r.sendFrom = v ?? r.sendFrom),
              ),
              const Text(' 〜 '),
              DropdownButton<int>(
                value: r.sendTo,
                items: [for (final t in times) DropdownMenuItem(value: t, child: Text(minLabel(t)))],
                onChanged: (v) => setState(() => r.sendTo = v ?? r.sendTo),
              ),
            ]),
            const Divider(),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: r.geoEntry,
              onChanged: (v) => setState(() => r.geoEntry = v),
              title: const Text('ジオフェンス入場時の通知', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('登録後に店舗の周辺エリアへ入った会員にも、掲載中の値下げを通知', style: TextStyle(fontSize: 12)),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      FilledButton(onPressed: () => widget.c.saveRules(Rules.fromJson(r.toJson())), child: const Text('保存')),
    ]);
  }
}

class _Logs extends StatelessWidget {
  const _Logs({required this.c});
  final AppController c;
  @override
  Widget build(BuildContext context) {
    final s = c.s;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
      Text('操作・システムのログ ${s.logs.length}件', style: const TextStyle(color: Colors.grey, fontSize: 12.5)),
      const SizedBox(height: 8),
      for (final l in s.logs.take(200))
        ListTile(
          dense: true,
          leading: Text(hm(l.at), style: const TextStyle(fontWeight: FontWeight.w800)),
          title: Text(l.text),
          subtitle: Text(l.who),
        ),
      const SizedBox(height: 8),
      Text('会員ID ${kPersonas.join('・')} は「お客さまアプリ」で操作できるデモ会員です', style: const TextStyle(fontSize: 12, color: Colors.grey)),
    ]);
  }
}

import 'package:flutter/material.dart';

import '../controller.dart';
import '../engine.dart';
import '../seed.dart';
import 'common.dart';

/// 操作パネル（テスト用・本番ビルドには含めない）。時刻・自分の位置・他の会員の動きを操作する
class ScenarioPanel extends StatelessWidget {
  const ScenarioPanel({super.key, required this.c});
  final AppController c;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final s = c.s;
        final m = c.meM;
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 60), children: [
              const Text('操作パネル（テスト用・本番アプリには含まれません）', style: TextStyle(fontSize: 12, color: Colors.grey)),
              SectionTitle('時刻', trailing: Text('${dateLabel(s.now)} ${hms(s.now)}', style: const TextStyle(fontWeight: FontWeight.w900))),
              SegmentedButton<double>(
                segments: const [
                  ButtonSegment(value: 1, label: Text('等速')),
                  ButtonSegment(value: 10, label: Text('10倍')),
                  ButtonSegment(value: 60, label: Text('60倍')),
                ],
                selected: {s.speed},
                onSelectionChanged: (v) => c.setSpeed(v.first),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: OutlinedButton(onPressed: () => c.advance(10), child: const Text('＋10分'))),
                const SizedBox(width: 8),
                Expanded(child: OutlinedButton(onPressed: () => c.advance(30), child: const Text('＋30分'))),
                const SizedBox(width: 8),
                Expanded(child: OutlinedButton(onPressed: () => c.advance(60), child: const Text('＋1時間'))),
              ]),
              const Text('時刻を進めると、予約したタイムセールの開始・掲載の終了・他の会員の開封／来店／購入が進みます',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
              SectionTitle('自分（お客さまアプリ）の位置', trailing: Text(m.loc ? (s.me.locFrozen ? '更新停止中' : '位置情報オン') : '位置情報オフ', style: const TextStyle(fontSize: 12))),
              const Text('地図をタップすると、その場所へ移動します（ジオフェンスの出入りを判定）', style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 6),
              TownMap(s: s, showMembers: true, onTapWorld: (x, y) => c.moveMe(x, y, label: '地図で指定')),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final p in kPlaces) ActionChip(label: Text(p.name), onPressed: () => c.moveMe(p.x, p.y, label: p.name)),
                for (final st in s.stores) ActionChip(avatar: const Icon(Icons.storefront, size: 16), label: Text('${st.name.replaceFirst('$kBrand ', '')}の店内'), onPressed: () => c.arriveAt(st.id)),
              ]),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: s.me.locFrozen,
                onChanged: c.setLocFrozen,
                title: const Text('位置情報の更新を止める'),
                subtitle: Text('電波が悪い・アプリを長く開いていない状態。${s.rules.locTtl}分を過ぎると「近く」の配信対象から外れます'),
              ),
              const SectionTitle('他の会員（模擬データ 79人）'),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: s.reactionsOn,
                onChanged: c.setReactions,
                title: const Text('通知への反応を再現する'),
                subtitle: const Text('配信後、他の会員が開封・来店・購入します（店員アプリ・本部で数字が動く）'),
              ),
              OutlinedButton.icon(onPressed: c.scatterOthers, icon: const Icon(Icons.shuffle), label: const Text('他の会員の位置を入れ替える')),
              const SectionTitle('初期化'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                FilledButton.tonal(onPressed: () => _confirm(context, 'standard', '標準（17:30・唐揚げを配信済み・18:00にタイムセール予約）'), child: const Text('標準')),
                FilledButton.tonal(onPressed: () => _confirm(context, 'rush', '閉店前ラッシュ（19:30・値下げ4件）'), child: const Text('閉店前ラッシュ')),
                FilledButton.tonal(onPressed: () => _confirm(context, 'empty', '何もない状態（17:30・値下げ0件）'), child: const Text('値下げなし')),
              ]),
              const SectionTitle('確認の流れ（例）'),
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(14),
                  child: Text(
                    '1. お客さま：規約に同意 → 位置情報・通知を許可 → カテゴリと距離を選ぶ\n'
                    '2. 店員：S101でログイン →「見切り品を登録」→ バーコード読み取り（商品をタップ）→ 値引き・数量 → 配信範囲を見て「登録して配信」\n'
                    '3. お客さま：画面上部に通知が届く → タップで詳細 → 道順 →「お店に着いた」\n'
                    '4. 店員：詳細の「販売を記録」で会員証を読み取り → お客さまの会員証タブに購入履歴\n'
                    '5. 操作パネル：自宅→「隣町（範囲外）」に移動して登録 → 通知が届かない（範囲外）\n'
                    '6. 操作パネル：「＋30分」→ 18:00のタイムセールが自動で配信される\n'
                    '7. 本部：配信ルールで上限を1通に → 2件目が届かないことを確認',
                    style: TextStyle(height: 1.8, fontSize: 13),
                  ),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }

  Future<void> _confirm(BuildContext context, String scenario, String label) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('初期化しますか？'),
        content: Text('$label\n\nお客さまアプリの同意・設定もやり直しになります。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('やめる')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('初期化')),
        ],
      ),
    );
    if (ok == true) await c.reset(scenario);
  }
}

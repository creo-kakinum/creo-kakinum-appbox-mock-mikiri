import 'package:flutter/material.dart';

import '../controller.dart';
import '../engine.dart';
import '../seed.dart';
import 'common.dart';

/// 操作パネル（テスト用・本番ビルドには含めない）。時刻・自分の位置・他の会員の動きを操作する
class ScenarioPanel extends StatelessWidget {
  const ScenarioPanel({super.key, required this.c, this.controller});
  final AppController c;
  final ScrollController? controller;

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
            child: ListView(controller: controller, padding: const EdgeInsets.fromLTRB(16, 0, 16, 60), children: [
              const Text('シナリオ操作', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              const Text('テスト用の操作です。本番アプリには含まれません', style: TextStyle(fontSize: 12, color: Colors.grey)),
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
              SectionTitle('${m.name}（お客さまアプリ）の位置', trailing: Text(m.loc ? (s.me.locFrozen ? '更新停止中' : '位置情報オン') : '位置情報オフ', style: const TextStyle(fontSize: 12))),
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
              const SectionTitle('他の会員（模擬データ 77人）'),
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
                    '7. 本部：配信ルールで上限を1通に → 2件目が届かないことを確認\n'
                    '\n【差別化機能】\n'
                    'A. 段階配信：店員の登録で数量3点 → まず近い6人だけに配信。「＋10分」で売れ残っていれば第2波\n'
                    'B. 間に合い予報・キープ：お客さまの詳細で予報を確認 →「15分キープ」→ 店員の詳細にキープが表示\n'
                    'C. 無駄足防止：お客さまで「行きたい」→ 店員で残り全部を販売記録 → お客さまに完売通知\n'
                    'D. 自動値下げ：登録時に「自動で段階値下げ」→「＋1時間」で自動的に半額・再配信\n'
                    'E. 帰り道モード：お客さまの設定でオン → 位置を「隣町」にしても、帰り道沿いのお店の値下げが届く（17〜20時）\n'
                    'F. 見える化：お客さまの会員証「救った食品」、本部の「差別化機能の効果」\n'
                    '\n【利用者の要望から】\n'
                    'G. ほしいものアラート：デモ 太郎は「唐揚げ」を登録済み。マイページで言葉を追加\n'
                    'H. 避けたい原材料：マイページで「卵」を選ぶ → 店員で幕の内弁当を登録 → 届かない\n'
                    'I. 商品の情報：詳細に消費期限・特定原材料・「売場と同じ価格・手数料なし」\n'
                    'J. 購入後の評価：会員証の購入履歴で満足／不満 → 店舗の満足度に反映\n'
                    'K. 値引き率の下限：本部の配信ルール（初期20%）。10%シールは選べない\n'
                    'L. 値下げが多い時間帯：店舗情報・店員ホームにグラフ。時間帯前に店員へリマインド',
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

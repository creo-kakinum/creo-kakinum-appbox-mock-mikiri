import 'dart:math';

import 'engine.dart';
import 'models.dart';

/// 架空の商品マスタ（JANは架空）
const List<Product> kProducts = [
  Product('4900000000011', '幕の内弁当', '惣菜・弁当', 498, allergens: ['卵','小麦','乳'], life: '本日 21:00'),
  Product('4900000000028', '若鶏の唐揚げ（8個入）', '惣菜・弁当', 398, allergens: ['小麦','卵'], life: '本日 21:00'),
  Product('4900000000035', '手巻寿司セット', '惣菜・弁当', 580, allergens: ['えび','かに','小麦','卵'], life: '本日 20:00'),
  Product('4900000000042', 'チキンサラダ', '惣菜・弁当', 298, allergens: ['卵','乳'], life: '本日 21:00'),
  Product('4900000000059', '国産若鶏むね肉（2枚）', '生鮮', 458, life: '明日まで'),
  Product('4900000000066', 'お刺身盛り合わせ', '生鮮', 780, allergens: ['えび'], life: '本日中'),
  Product('4900000000073', 'カットフルーツ', '生鮮', 398, life: '本日中'),
  Product('4900000000080', '食パン（6枚切）', 'パン・日配', 168, allergens: ['小麦','乳'], life: '明日まで'),
  Product('4900000000097', '牛乳 1000ml', 'パン・日配', 228, allergens: ['乳'], life: '明日まで'),
  Product('4900000000103', 'ヨーグルト（4個パック）', 'パン・日配', 158, allergens: ['乳'], life: 'あさってまで'),
  Product('4900000000110', '絹ごし豆腐（3個パック）', 'パン・日配', 98, life: '明日まで'),
  Product('4900000000127', '目薬（旧パッケージ）', '医薬品・日用品', 680, life: '使用期限 2027年3月'),
  Product('4900000000134', 'ティッシュ 5箱', '医薬品・日用品', 348),
  Product('4900000000141', '不織布マスク 50枚', '医薬品・日用品', 598),
  Product('4900000000158', '日焼け止め（季節品）', '化粧品', 1280, life: '使用期限 2027年8月'),
  Product('4900000000165', '薬用リップクリーム', '化粧品', 450, life: '使用期限 2028年1月'),
];

Product? productByJan(String jan) {
  for (final p in kProducts) {
    if (p.jan == jan) return p;
  }
  return null;
}

/// 地図上の目印（位置のプリセット）
class Place {
  const Place(this.name, this.x, this.y);
  final String name;
  final double x;
  final double y;
}

const List<Place> kPlaces = [
  Place('自宅', 1080, 1720),
  Place('駅（みどり台駅）', 1500, 1380),
  Place('駅前店の前', 1560, 1160),
  Place('会社（オフィス街）', 2520, 520),
  Place('北口の公園', 620, 360),
  Place('隣町（範囲外）', 2900, 2250),
];

const String kMeId = 'M001';

/// モックで切り替えられるお客さま（会員）
const List<String> kPersonas = ['M001', 'M002', 'M003'];
const Map<String, String> kPersonaNote = {
  'M001': '初めて使う',
  'M002': '会社帰り・帰り道モード',
  'M003': '位置情報オフ・お気に入り店舗のみ',
};
const String kStaffPin = '1234';

/// 店員の模擬アカウント
const Map<String, String> kStaff = {
  'S101': '佐藤（駅前店）',
  'S201': '鈴木（中央通り店）',
  'S301': '高橋（北口店）',
};

/// 初期状態。scenario：standard（標準）/ rush（閉店前ラッシュ）/ empty（何もない状態）
AppState seedState({String scenario = 'standard'}) {
  final start = DateTime(2026, 12, 11, scenario == 'rush' ? 19 : 17, 30).millisecondsSinceEpoch;
  final stores = [
    Store(id: 'S1', name: 'みどりドラッグ 駅前店', address: 'みどり台1-2-3（架空）', phone: '000-0000-0001', x: 1500, y: 1200, radius: 800, openMin: 9 * 60, closeMin: 22 * 60),
    Store(id: 'S2', name: 'みどりドラッグ 中央通り店', address: 'みどり台3-8-1（架空）', phone: '000-0000-0002', x: 2350, y: 720, radius: 800, openMin: 9 * 60, closeMin: 21 * 60),
    Store(id: 'S3', name: 'みどりドラッグ 北口店', address: 'みどり台北5-1（架空）', phone: '000-0000-0003', x: 700, y: 520, radius: 700, openMin: 10 * 60, closeMin: 21 * 60),
  ];
  final rnd = Random(7);
  // 過去14日間の値下げ件数（時間帯別）と、お客さまの評価（模擬データ）
  const peaks = {'S1': [17, 18, 19], 'S2': [18, 19, 20], 'S3': [16, 17, 18]};
  for (final st in stores) {
    for (var h = 0; h < 24; h++) {
      if (h < st.openMin ~/ 60 || h >= st.closeMin ~/ 60) continue;
      final pk = peaks[st.id]!;
      st.hist[h] = pk.contains(h) ? 14 + rnd.nextInt(12) : (h >= 12 ? 2 + rnd.nextInt(5) : rnd.nextInt(3));
    }
  }
  stores[0]
    ..good = 128
    ..bad = 6
    ..voices = ['揚げたてに近くておいしかった', '表示どおりの価格でした', '店員さんがすぐ案内してくれた'];
  stores[1]
    ..good = 74
    ..bad = 9
    ..voices = ['お弁当が少し硬かった', '量が多くて満足'];
  stores[2]
    ..good = 51
    ..bad = 2
    ..voices = ['パンがまだふわふわ', 'アレルギー表示があって安心'];
  final members = <Member>[];
  final me = Member(
    id: kMeId,
    name: 'デモ 花子',
    x: kPlaces[0].x,
    y: kPlaces[0].y,
    locAge: 0,
    notif: false,
    loc: false,
    cats: ['惣菜・弁当', '生鮮', 'パン・日配'],
    distance: 1000,
    fromMin: 9 * 60,
    toMin: 21 * 60,
    fav: ['S1'],
  );
  // 帰り道モード（初期はオフ）：会社（オフィス街）→ 自宅
  me
    ..hx = kPlaces[0].x
    ..hy = kPlaces[0].y
    ..ox = kPlaces[3].x
    ..oy = kPlaces[3].y;
  members.add(me);
  // デモ 太郎：会社帰りに寄る（帰り道モード・初期設定済み）
  members.add(Member(
    id: 'M002',
    name: 'デモ 太郎',
    x: kPlaces[3].x,
    y: kPlaces[3].y,
    locAge: 0,
    notif: true,
    loc: true,
    cats: ['惣菜・弁当', '生鮮'],
    distance: 500,
    fromMin: 9 * 60,
    toMin: 21 * 60,
    fav: <String>[],
  )
    ..commute = true
    ..hx = kPlaces[0].x + 300
    ..hy = kPlaces[0].y - 80
    ..ox = kPlaces[3].x
    ..oy = kPlaces[3].y
    ..commFrom = 17 * 60
    ..commTo = 20 * 60
    ..watch = ['唐揚げ']);
  // デモ 恵子：位置情報はオフ、お気に入り店舗の値下げだけ受け取る（初期設定済み）
  members.add(Member(
    id: 'M003',
    name: 'デモ 恵子',
    x: kPlaces[4].x,
    y: kPlaces[4].y,
    locAge: 0,
    notif: true,
    loc: false,
    cats: ['パン・日配', '医薬品・日用品', '化粧品', '惣菜・弁当'],
    distance: 1000,
    fromMin: 9 * 60,
    toMin: 21 * 60,
    fav: ['S1', 'S3'],
  )
    ..hx = kPlaces[4].x
    ..hy = kPlaces[4].y
    ..ox = kPlaces[3].x
    ..oy = kPlaces[3].y);
  const surnames = ['青木', '石井', '上田', '江口', '大野', '加藤', '木村', '工藤', '小林', '斎藤', '清水', '田中', '千葉', '中村', '西田', '野口', '橋本', '藤井', '松本', '森'];
  for (var i = 4; i <= 80; i++) {
    final st = stores[rnd.nextInt(3)];
    final ang = rnd.nextDouble() * pi * 2;
    final r = 120 + rnd.nextDouble() * 1500 * (rnd.nextDouble() < .75 ? .6 : 1.2);
    final x = (st.x + cos(ang) * r).clamp(40.0, 2960.0).toDouble();
    final y = (st.y + sin(ang) * r).clamp(40.0, 2360.0).toDouble();
    final cats = <String>[];
    for (final c in kCats) {
      if (rnd.nextDouble() < .45) cats.add(c);
    }
    if (cats.isEmpty) cats.add(kCats[rnd.nextInt(kCats.length)]);
    final evening = rnd.nextDouble() < .25;
    members.add(Member(
      id: 'M${i.toString().padLeft(3, '0')}',
      name: '${surnames[rnd.nextInt(surnames.length)]} さん',
      x: x,
      y: y,
      locAge: rnd.nextDouble() < .78 ? rnd.nextInt(25) : 35 + rnd.nextInt(200),
      notif: rnd.nextDouble() < .84,
      loc: rnd.nextDouble() < .72,
      cats: cats,
      distance: [500, 1000, 1000, 2000][rnd.nextInt(4)],
      fromMin: evening ? 16 * 60 : 9 * 60,
      toMin: 21 * 60,
      fav: rnd.nextDouble() < .45 ? [st.id] : <String>[],
    ));
    if (rnd.nextDouble() < .25) {
      // 約4人に1人は帰り道モード（会社の近く → 自宅）
      final m = members.last;
      m
        ..commute = true
        ..hx = m.x
        ..hy = m.y
        ..ox = 2300 + rnd.nextDouble() * 500
        ..oy = 300 + rnd.nextDouble() * 400
        ..commFrom = 17 * 60
        ..commTo = 20 * 60;
    }
  }
  final s = AppState(now: start, stores: stores, members: members, deals: []);
  for (final pid in ['M002', 'M003']) {
    s.mes[pid] = MyApp()
      ..agreed = true
      ..locAsked = true
      ..notifAsked = true
      ..setupDone = true
      ..loggedIn = true;
    memberById(s, pid).locAt = start;
  }
  if (scenario == 'empty') return s;

  // すでに登録・配信済みの見切り品（駅前店）
  final p = productByJan('4900000000028')!;
  final d = newDeal(
    s,
    storeId: 'S1',
    kind: 'mikiri',
    title: p.name,
    cat: p.cat,
    jan: p.jan,
    price: p.price,
    sale: 278,
    percent: 30,
    qty: 6,
    startAt: start - 20 * 60000,
    endAt: closeAt(s, stores[0]),
    radius: 1000,
    toNear: true,
    toFav: true,
    message: '',
    staff: 'S101',
    photo: true,
  );
  d.message = autoMessage(s, d);
  s.deals.add(d);
  final saveNow = s.now;
  s.now = d.startAt;
  deliver(s, d, label: '登録時の配信');
  s.now = saveNow;
  // 20分前の配信なので、反応の一部はすでに済んでいる
  processReactions(s);

  // 予約中のタイムセール（中央通り店 18:00〜19:00 惣菜全品20%引き）
  final t = newDeal(
    s,
    storeId: 'S2',
    kind: 'timesale',
    title: '惣菜・弁当 全品20%引き',
    cat: '惣菜・弁当',
    jan: '',
    price: 0,
    sale: 0,
    percent: 20,
    qty: 0,
    startAt: DateTime(2026, 12, 11, scenario == 'rush' ? 19 : 18, scenario == 'rush' ? 45 : 0).millisecondsSinceEpoch,
    endAt: DateTime(2026, 12, 11, scenario == 'rush' ? 20 : 19, scenario == 'rush' ? 45 : 0).millisecondsSinceEpoch,
    radius: 1200,
    toNear: true,
    toFav: true,
    message: '',
    staff: 'S201',
  );
  t.status = 'scheduled';
  t.message = autoMessage(s, t);
  s.deals.add(t);

  if (scenario == 'rush') {
    for (final jan in ['4900000000011', '4900000000066', '4900000000080']) {
      final q = productByJan(jan)!;
      final st = jan == '4900000000066' ? 'S3' : 'S1';
      final dd = newDeal(
        s,
        storeId: st,
        kind: 'mikiri',
        title: q.name,
        cat: q.cat,
        jan: q.jan,
        price: q.price,
        sale: (q.price / 2).round(),
        percent: 50,
        qty: 4,
        startAt: s.now - 5 * 60000,
        endAt: closeAt(s, storeById(s, st)),
        radius: 1000,
        toNear: true,
        toFav: true,
        message: '',
        staff: st == 'S1' ? 'S101' : 'S301',
      );
      dd.message = autoMessage(s, dd);
      s.deals.add(dd);
      deliver(s, dd, label: '登録時の配信');
    }
  }
  s.logs.add(LogEntry(s.now, 'システム', '模擬データで初期化（${scenario == 'rush' ? '閉店前ラッシュ' : '標準'}）'));
  return s;
}

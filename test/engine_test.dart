import 'package:flutter_test/flutter_test.dart';
import 'package:mikiri/engine.dart';
import 'package:mikiri/models.dart';
import 'package:mikiri/seed.dart';

/// 配信の判定（近隣会員の抽出・上限・ジオフェンス）のテスト
AppState ready() {
  final s = seedState(scenario: 'empty');
  final m = me(s);
  s.me
    ..agreed = true
    ..locAsked = true
    ..notifAsked = true
    ..setupDone = true
    ..loggedIn = true;
  m
    ..notif = true
    ..loc = true
    ..locAt = s.now
    ..cats = ['惣菜・弁当']
    ..distance = 1000
    ..fav = [];
  return s;
}

Deal mk(AppState s, {String store = 'S1', String cat = '惣菜・弁当', int radius = 1000}) {
  final d = newDeal(s,
      storeId: store,
      kind: 'mikiri',
      title: 'テスト弁当',
      cat: cat,
      jan: '',
      price: 500,
      sale: 350,
      percent: 30,
      qty: 3,
      startAt: s.now,
      endAt: s.now + 3600000,
      radius: radius,
      toNear: true,
      toFav: false,
      message: 'msg',
      staff: 'S101');
  d.wave = false;
  s.deals.add(d);
  return d;
}

void main() {
  test('近くにいて条件が合えば届く', () {
    final s = ready();
    final d = mk(s);
    final n = deliver(s, d, label: 't');
    expect(n, isNotNull);
    expect(d.sentTo, contains(kMeId));
    expect(d.funnels.single.sent, d.sentTo.length);
  });

  test('範囲外・カテゴリ違い・位置が古いと届かない', () {
    var s = ready();
    me(s).x = 2900;
    me(s).y = 2250;
    expect(deliver(s, mk(s), label: 't'), isNull);

    s = ready();
    expect(deliver(s, mk(s, cat: '化粧品'), label: 't'), isNull);

    s = ready();
    me(s).locAt = s.now - 31 * 60000;
    expect(deliver(s, mk(s), label: 't'), isNull);
  });

  test('お気に入り店舗なら遠くても届く', () {
    final s = ready();
    me(s)
      ..x = 2900
      ..y = 2250
      ..fav = ['S1'];
    final d = mk(s)..toFav = true;
    expect(deliver(s, d, label: 't'), isNotNull);
  });

  test('会員の1日の受信上限', () {
    final s = ready();
    s.rules.memberDailyCap = 1;
    expect(deliver(s, mk(s), label: 't'), isNotNull);
    expect(deliver(s, mk(s), label: 't'), isNull);
  });

  test('店舗の1日の配信上限と配信停止時間帯', () {
    var s = ready();
    s.rules.storeDailyCap = 1;
    deliver(s, mk(s), label: 't');
    final d2 = mk(s);
    deliver(s, d2, label: 't');
    expect(d2.funnels.single.blocked, isNotEmpty);
    expect(d2.sentTo, isEmpty);

    s = ready();
    s.now = atMinOfDay(s.now, 21 * 60 + 30);
    me(s).locAt = s.now;
    final d3 = mk(s);
    deliver(s, d3, label: 't');
    expect(d3.funnels.single.blocked, contains('配信停止時間帯'));
  });

  test('ジオフェンスに入ると掲載中の値下げが届く', () {
    final s = ready();
    me(s)
      ..x = 2900
      ..y = 2250;
    final d = mk(s);
    deliver(s, d, label: 't');
    expect(d.sentTo.contains(kMeId), isFalse);
    final st = storeById(s, 'S1');
    me(s)
      ..x = st.x + 300
      ..y = st.y;
    final out = geoCheck(s);
    expect(out.length, 1);
    expect(d.sentTo, contains(kMeId));
    // 入店で来店を記録
    me(s)
      ..x = st.x
      ..y = st.y;
    geoCheck(s);
    expect(s.me.visited, contains(d.id));
  });

  test('予約したタイムセールは開始時刻に配信、終了時刻に終了', () {
    final s = ready();
    final t = newDeal(s,
        storeId: 'S1',
        kind: 'timesale',
        title: '惣菜 20%',
        cat: '惣菜・弁当',
        jan: '',
        price: 0,
        sale: 0,
        percent: 20,
        qty: 0,
        startAt: s.now + 600000,
        endAt: s.now + 1200000,
        radius: 1000,
        toNear: true,
        toFav: true,
        message: '',
        staff: 'S101');
    s.deals.add(t);
    expect(t.status, 'scheduled');
    s.now += 600000;
    me(s).locAt = s.now;
    final out = onTime(s);
    expect(t.status, 'active');
    expect(out, isNotEmpty);
    s.now += 600000;
    onTime(s);
    expect(t.status, 'ended');
  });

  test('他の会員の反応は数量を超えて売れない', () {
    final s = seedState();
    s.now += 3 * 3600000;
    processReactions(s);
    for (final d in s.deals.where((d) => d.isMikiri)) {
      expect(d.sold <= d.qty, isTrue);
    }
  });

  test('値引き後の価格', () {
    expect(salePrice(398, 30), 278);
    expect(salePrice(500, 50), 250);
    expect(yen(1280), '1,280円');
  });

  test('段階配信：まず残数に見合う人数だけ送り、売れ残れば次の波、完売で打ち切り', () {
    final s = ready();
    final d = mk(s)..wave = true;
    d.qty = 1; // 1点 → 1波3人
    deliver(s, d, label: 't');
    expect(d.funnels.single.sent, lessThanOrEqualTo(3));
    final queued = d.waveQueue.length;
    s.now += kWaveMin * 60000;
    me(s).locAt = s.now;
    onTime(s);
    if (queued > 0) expect(d.waveNo, 2);
    d.sold = d.qty;
    markSoldOut(s, d, 'test');
    expect(d.waveQueue, isEmpty);
    expect(d.status, 'soldout');
  });

  test('キープは1人1点・残数から引かれ、期限切れで戻る', () {
    final s = ready();
    final d = mk(s);
    final before = d.left;
    expect(keep(s, d, kMeId), isNull);
    expect(d.left, before - 1);
    expect(keep(s, d, kMeId), isNotNull);
    s.now += (kKeepMin + 1) * 60000;
    me(s).locAt = s.now;
    onTime(s);
    expect(d.left, before);
  });

  test('向かっている人には完売を知らせる', () {
    final s = ready();
    final d = mk(s);
    s.me.heading.add(d.id);
    d.sold = d.qty;
    final n = markSoldOut(s, d, 'test');
    expect(n, isNotNull);
    expect(n!.kind, 'soldout');
    expect(d.avoided, greaterThanOrEqualTo(1));
  });

  test('帰り道モード：現在地が遠くても帰り道沿いのお店は対象', () {
    final s = ready();
    final m = me(s)
      ..x = 2900
      ..y = 2250
      ..commute = true
      ..commFrom = 0
      ..commTo = 24 * 60;
    // 駅前店（1500,1200）を通る帰り道
    m
      ..ox = 2500
      ..oy = 500
      ..hx = 500
      ..hy = 1900;
    expect(onCommute(s, m, storeById(s, 'S1')), isTrue);
    final d = mk(s);
    expect(deliver(s, d, label: 't'), isNotNull);
  });

  test('自動値下げ', () {
    final s = ready();
    final d = mk(s)
      ..autoAt = s.now + 600000
      ..autoPercent = 50;
    deliver(s, d, label: 't');
    s.now += 600000;
    me(s).locAt = s.now;
    onTime(s);
    expect(d.percent, 50);
    expect(d.autoDone, isTrue);
  });

  test('ほしいものアラート：カテゴリ外でも登録語を含めば届く', () {
    final s = ready();
    me(s).cats = ['化粧品'];
    expect(deliver(s, mk(s), label: 't'), isNull);
    me(s).watch = ['弁当'];
    final n = deliver(s, mk(s), label: 't');
    expect(n, isNotNull);
    expect(n!.title, contains('ほしいもの'));
  });

  test('避けたい原材料を含む値下げは届かない', () {
    final s = ready();
    final d = mk(s)..allergens = ['卵', '小麦'];
    me(s).avoid = ['卵'];
    expect(deliver(s, d, label: 't'), isNull);
    expect(d.funnels.last.allergy, greaterThan(0));
  });

  test('購入の評価が店舗の満足度に反映される', () {
    final s = ready();
    final st = storeById(s, 'S1');
    final g = st.good;
    final p = Purchase(at: s.now, dealId: 'x', name: 'テスト', storeId: 'S1', qty: 1, price: 500, sale: 350);
    ratePurchase(s, p, 1, ['おいしかった']);
    expect(st.good, g + 1);
    expect(st.voices.first, 'おいしかった');
    ratePurchase(s, p, -1, []);
    expect(st.good, g);
  });

  test('商品マスタの特定原材料が値下げに付く', () {
    final s = ready();
    final d = newDeal(s, storeId: 'S1', kind: 'mikiri', title: '牛乳', cat: 'パン・日配', jan: '4900000000097', price: 228, sale: 114, percent: 50, qty: 1,
        startAt: s.now, endAt: s.now + 1000, radius: 500, toNear: true, toFav: false, message: '', staff: 'S101');
    expect(d.allergens, ['乳']);
    expect(peakHours(storeById(s, 'S1')), isNotEmpty);
  });
}

import 'dart:math';

import 'models.dart';
import 'seed.dart';

/// 業務ロジック（画面から独立。テスト対象）
/// ジオフェンス判定・近隣会員の抽出・配信・反応の再現はすべてアプリ内の計算で行い、
/// 実際の位置情報・プッシュ通知・サーバーは使わない。

const int kStoreDoor = 80; // 入店とみなす距離（m）

Store storeById(AppState s, String id) => s.stores.firstWhere((e) => e.id == id, orElse: () => s.stores.first);
Member memberById(AppState s, String id) => s.members.firstWhere((e) => e.id == id, orElse: () => s.members.first);
Member me(AppState s) => memberById(s, s.meId);
bool isPersona(String id) => kPersonas.contains(id);

/// 表示中の会員宛てのお知らせ
List<Notice> myNotices(AppState s) => s.notices.where((n) => n.memberId == s.meId).toList();
Deal? dealById(AppState s, String id) {
  for (final d in s.deals) {
    if (d.id == id) return d;
  }
  return null;
}

double distXY(double ax, double ay, double bx, double by) => sqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by));
double distTo(Member m, Store st) => distXY(m.x, m.y, st.x, st.y);

/// 点から線分（会社→自宅）までの距離
double segDist(double px, double py, double ax, double ay, double bx, double by) {
  final dx = bx - ax, dy = by - ay;
  final l2 = dx * dx + dy * dy;
  if (l2 == 0) return distXY(px, py, ax, ay);
  var t = ((px - ax) * dx + (py - ay) * dy) / l2;
  if (t < 0) t = 0;
  if (t > 1) t = 1;
  return distXY(px, py, ax + t * dx, ay + t * dy);
}

const int kRouteWidth = 400; // 帰り道から何mまでのお店を対象にするか
const int kWaveMin = 5; // 段階配信の間隔（分）
const int kKeepMin = 15; // キープの時間（分）

/// 帰り道モードの対象か（時間帯の内で、帰り道からkRouteWidth以内のお店）
bool onCommute(AppState s, Member m, Store st) =>
    m.commute && inWindow(minOfDay(s.now), m.commFrom, m.commTo) && segDist(st.x, st.y, m.ox, m.oy, m.hx, m.hy) <= kRouteWidth;

String dayKey(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';
}

int minOfDay(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return d.hour * 60 + d.minute;
}

int atMinOfDay(int ms, int min) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return DateTime(d.year, d.month, d.day, min ~/ 60, min % 60).millisecondsSinceEpoch;
}

int closeAt(AppState s, Store st) => atMinOfDay(s.now, st.closeMin);
bool storeOpen(AppState s, Store st) {
  final m = minOfDay(s.now);
  return m >= st.openMin && m < st.closeMin;
}

String two(int n) => n.toString().padLeft(2, '0');
String hm(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${two(d.hour)}:${two(d.minute)}';
}

String hms(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
}

String minLabel(int min) => '${two(min ~/ 60)}:${two(min % 60)}';

String dateLabel(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  const w = ['月', '火', '水', '木', '金', '土', '日'];
  return '${d.month}/${d.day}（${w[d.weekday - 1]}）';
}

String yen(int v) {
  final s = v.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return '${v < 0 ? '-' : ''}$b円';
}

String distLabel(double m) => m < 1000 ? '${(m / 10).round() * 10}m' : '${(m / 1000).toStringAsFixed(1)}km';

/// 徒歩の目安（分速80m）
int walkMin(double m) => max(1, (m / 80).ceil());

/// 残り時間の表示
String leftLabel(AppState s, Deal d) {
  final ms = d.endAt - s.now;
  if (ms <= 0) return '終了';
  final m = ms ~/ 60000;
  if (m >= 60) return 'あと${m ~/ 60}時間${m % 60}分';
  final sec = (ms % 60000) ~/ 1000;
  return 'あと$m分${two(sec)}秒';
}

String statusLabel(Deal d) {
  switch (d.status) {
    case 'scheduled':
      return '予約中';
    case 'active':
      return '値下げ中';
    case 'soldout':
      return '完売';
    case 'ended':
      return '終了';
    case 'canceled':
      return '取消';
  }
  return d.status;
}

String dealHeadline(Deal d) => d.isMikiri ? '${d.title} ${d.percent}%引き' : d.title;

/// 値引き後の価格（1円未満は切り捨て）
int salePrice(int price, int percent) => (price * (100 - percent) / 100).floor();

String newId(AppState s, String prefix) {
  s.seq++;
  return '$prefix${s.seq}';
}

Deal newDeal(
  AppState s, {
  required String storeId,
  required String kind,
  required String title,
  required String cat,
  required String jan,
  required int price,
  required int sale,
  required int percent,
  required int qty,
  required int startAt,
  required int endAt,
  required int radius,
  required bool toNear,
  required bool toFav,
  required String message,
  required String staff,
  bool photo = false,
}) {
  return Deal(
    id: newId(s, 'D'),
    storeId: storeId,
    kind: kind,
    title: title,
    cat: cat,
    jan: jan,
    price: price,
    sale: sale,
    percent: percent,
    qty: qty,
    createdAt: s.now,
    startAt: startAt,
    endAt: endAt,
    radius: radius,
    toNear: toNear,
    toFav: toFav,
    message: message,
    staff: staff,
    status: startAt > s.now ? 'scheduled' : 'active',
    photo: photo,
  )
    ..allergens = [...?productByJan(jan)?.allergens]
    ..expiry = productByJan(jan)?.life ?? '';
}

/// ほしいものアラートに当たる言葉（なければ空）
String watchHit(Member m, Deal d) {
  for (final w in m.watch) {
    if (w.isNotEmpty && d.title.contains(w)) return w;
  }
  return '';
}

/// 避けたい原材料のうち、この商品に含まれるもの
List<String> allergyHit(Member m, Deal d) => d.allergens.where(m.avoid.contains).toList();

/// 値下げが多い時間帯（多い順に上位3つの時）
List<int> peakHours(Store st) {
  final hs = List.generate(24, (i) => i)..sort((a, b) => st.hist[b].compareTo(st.hist[a]));
  return hs.take(3).toList()..sort();
}

/// 店舗の満足度（%）。評価がなければ null
int? satisfaction(Store st) => st.good + st.bad == 0 ? null : (st.good * 100 / (st.good + st.bad)).round();

/// 購入の評価を店舗に反映する
void ratePurchase(AppState s, Purchase p, int rating, List<String> tags) {
  final st = storeById(s, p.storeId);
  if (p.rating == 1) st.good--;
  if (p.rating == -1) st.bad--;
  p.rating = rating;
  p.tags = tags;
  if (rating == 1) st.good++;
  if (rating == -1) st.bad++;
  if (tags.isNotEmpty) {
    st.voices.insert(0, tags.join('・'));
    if (st.voices.length > 6) st.voices.removeLast();
  }
}

/// 店員向けリマインド：値下げが多い時間帯なのに、直近60分に登録がない
String? staffReminder(AppState s, String storeId) {
  final st = storeById(s, storeId);
  final h = DateTime.fromMillisecondsSinceEpoch(s.now).hour;
  final pk = peakHours(st);
  if (!pk.contains(h) && !pk.contains(h + 1)) return null;
  final recent = s.deals.any((d) => d.storeId == storeId && s.now - d.createdAt < 60 * 60000);
  if (recent) return null;
  final when = pk.contains(h) ? '今' : '${h + 1}時から';
  return '$whenは、この店で値下げが多い時間帯です（過去14日）。売場の見切り品をアプリにも登録しましょう';
}

/// 通知文の自動作成
String autoMessage(AppState s, Deal d) {
  final st = storeById(s, d.storeId);
  final short = st.name.replaceFirst('みどりドラッグ ', '');
  if (d.isMikiri) {
    return '【$short】${d.title}が${d.percent}%引き ${yen(d.price)}→${yen(d.sale)}（残り${d.left}点・${hm(d.endAt)}まで）';
  }
  return '【$short】${hm(d.startAt)}〜${hm(d.endAt)} ${d.title}！お近くの方はぜひお立ち寄りください';
}

/// 位置情報が新しいか（本部の「位置情報の有効期限」以内）
bool locFresh(AppState s, Member m) {
  if (isPersona(m.id)) return s.now - m.locAt <= s.rules.locTtl * 60000;
  return m.locAge <= s.rules.locTtl;
}

int recvToday(AppState s, Member m) => m.recvDay == dayKey(s.now) ? m.recvCount : 0;
void countRecv(AppState s, Member m) {
  final k = dayKey(s.now);
  if (m.recvDay != k) {
    m.recvDay = k;
    m.recvCount = 0;
  }
  m.recvCount++;
}

bool inWindow(int min, int from, int to) => from <= to ? (min >= from && min < to) : (min >= from || min < to);

String storeSentKey(AppState s, String storeId) => '$storeId|${dayKey(s.now)}';
int storeSentToday(AppState s, String storeId) => s.storeSent[storeSentKey(s, storeId)] ?? 0;

/// 近隣会員の抽出（配信前のプレビューにも使う）
class Extraction {
  int total = 0;
  int notif = 0;
  int near = 0;
  int fav = 0;
  int route = 0;
  int area = 0;
  int stale = 0;
  int cat = 0;
  int time = 0;
  int cap = 0;
  int watch = 0;
  int allergy = 0;
  List<String> targets = [];
  String blocked = '';
}

Extraction extract(AppState s, Deal d, {bool again = false}) {
  final e = Extraction();
  final st = storeById(s, d.storeId);
  final nowMin = minOfDay(s.now);
  if (!inWindow(nowMin, s.rules.sendFrom, s.rules.sendTo)) {
    e.blocked = '配信停止時間帯（${minLabel(s.rules.sendTo)}〜${minLabel(s.rules.sendFrom)}）のため配信せず、アプリ掲載のみ';
  } else if (storeSentToday(s, st.id) >= s.rules.storeDailyCap) {
    e.blocked = '店舗の1日の配信上限（${s.rules.storeDailyCap}回）に達したため配信せず、アプリ掲載のみ';
  }
  for (final m in s.members) {
    if (!again && d.sentTo.contains(m.id)) continue;
    e.total++;
    if (!m.notif) continue;
    e.notif++;
    final dist = distTo(m, st);
    final inRange = dist <= min(d.radius, m.distance);
    final near = d.toNear && m.loc && inRange && locFresh(s, m);
    if (d.toNear && m.loc && inRange && !locFresh(s, m)) e.stale++;
    final fav = d.toFav && m.fav.contains(st.id);
    final route = d.toNear && !near && onCommute(s, m, st);
    if (!near && !fav && !route) continue;
    if (near) {
      e.near++;
    } else if (route) {
      e.route++;
    } else {
      e.fav++;
    }
    e.area++;
    if (allergyHit(m, d).isNotEmpty) {
      e.allergy++;
      continue;
    }
    final w = watchHit(m, d).isNotEmpty;
    if (!m.cats.contains(d.cat) && !w) continue;
    if (w) e.watch++;
    e.cat++;
    if (!inWindow(nowMin, m.fromMin, m.toMin)) continue;
    e.time++;
    if (recvToday(s, m) >= s.rules.memberDailyCap) continue;
    e.cap++;
    e.targets.add(m.id);
  }
  // 近い順（段階配信で近い人から届けるため）
  e.targets.sort((a, b) => distTo(memberById(s, a), st).compareTo(distTo(memberById(s, b), st)));
  return e;
}

/// 1回の段階配信で送る人数（残数の2倍、最低3人）
int waveSize(Deal d) => d.left * 2 < 3 ? 3 : d.left * 2;

Funnel _funnel(AppState s, Extraction e, int sent, String label, {String blocked = ''}) => Funnel(
      at: s.now,
      total: e.total,
      notif: e.notif,
      area: e.area,
      near: e.near,
      fav: e.fav,
      route: e.route,
      watch: e.watch,
      allergy: e.allergy,
      stale: e.stale,
      cat: e.cat,
      time: e.time,
      cap: e.cap,
      sent: sent,
      label: label,
      blocked: blocked,
    );

/// 抽出した会員に即時配信する。この端末の会員（M001）宛てのお知らせを返す
/// 段階配信のときは、近い順に残数に見合う人数だけ送り、残りは次の波に回す
Notice? deliver(AppState s, Deal d, {required String label, bool again = false}) {
  final e = extract(s, d, again: again);
  if (e.blocked.isNotEmpty || e.targets.isEmpty) {
    d.funnels.add(_funnel(s, e, 0, label, blocked: e.blocked));
    return null;
  }
  var ids = e.targets;
  var lab = label;
  if (d.wave && d.isMikiri && !again) {
    final n = waveSize(d);
    if (ids.length > n) {
      d.waveQueue = ids.sublist(n);
      ids = ids.sublist(0, n);
      d.nextWaveAt = s.now + kWaveMin * 60000;
    }
    d.waveNo = 1;
    lab = '$label・第1波（近い順に${ids.length}人）';
  }
  d.funnels.add(_funnel(s, e, ids.length, lab));
  s.storeSent[storeSentKey(s, d.storeId)] = storeSentToday(s, d.storeId) + 1;
  return sendTo(s, d, ids, again: again);
}

/// 指定した会員に送る（受信数の加算・お知らせ・他の会員の反応の予定）
Notice? sendTo(AppState s, Deal d, List<String> ids, {bool again = false, String kind = ''}) {
  Notice? mine;
  final st = storeById(s, d.storeId);
  for (final id in ids) {
    final m = memberById(s, id);
    countRecv(s, m);
    if (!d.sentTo.contains(id)) d.sentTo.add(id);
    if (isPersona(id)) {
      final k = kind.isNotEmpty ? kind : (again ? 'again' : 'deal');
      final n = Notice(
        memberId: id,
        id: newId(s, 'N'),
        dealId: d.id,
        storeId: d.storeId,
        kind: k,
        title: k == 'auto'
            ? '自動値下げ！${st.name}'
            : (!again && watchHit(memberById(s, id), d).isNotEmpty)
            ? 'ほしいもの「${watchHit(memberById(s, id), d)}」が値下げ｜${st.name}'
            : (again ? 'さらに値下げ！${st.name}' : (d.isMikiri ? '値下げのお知らせ｜${st.name}' : 'タイムセール開始｜${st.name}')),
        body: d.message,
        at: s.now,
      );
      s.notices.insert(0, n);
      if (id == s.meId) mine = n;
    } else if (!d.reactions.any((r) => r.memberId == id)) {
      d.reactions.add(scheduleReaction(s, d, m));
    }
  }
  return mine;
}

/// 段階配信の次の波（売れ残っていれば、範囲を広げて次に近い人へ）
Notice? nextWave(AppState s, Deal d, {bool manual = false}) {
  if (!d.live || d.waveQueue.isEmpty) return null;
  if (d.left == 0) return null;
  final e = extract(s, d);
  if (e.blocked.isNotEmpty) {
    d.nextWaveAt = s.now + kWaveMin * 60000;
    return null;
  }
  final ok = d.waveQueue.where((id) => e.targets.contains(id) && !d.sentTo.contains(id)).toList();
  final n = waveSize(d);
  final ids = ok.length > n ? ok.sublist(0, n) : ok;
  d.waveQueue = ok.length > n ? ok.sublist(n) : <String>[];
  if (ids.isEmpty) return null;
  d.waveNo++;
  d.nextWaveAt = d.waveQueue.isEmpty ? 0 : s.now + kWaveMin * 60000;
  d.funnels.add(_funnel(s, e, ids.length, '第${d.waveNo}波（売れ残りのため範囲を広げて${ids.length}人に追加配信${manual ? '・手動' : ''}）'));
  s.logs.insert(0, LogEntry(s.now, storeById(s, d.storeId).name, '${d.title} 段階配信 第${d.waveNo}波 ${ids.length}人（残り${d.left}点）'));
  return sendTo(s, d, ids);
}

/// さらに値下げして再配信（店員の操作・自動値下げの両方で使う）
Notice? applyRemark(AppState s, Deal d, int percent, {required String label, String kind = ''}) {
  d.percent = percent;
  d.sale = salePrice(d.price, percent);
  d.extra++;
  d.message = autoMessage(s, d);
  final e = extract(s, d, again: true);
  if (e.blocked.isNotEmpty || e.targets.isEmpty) {
    d.funnels.add(_funnel(s, e, 0, label, blocked: e.blocked));
    return null;
  }
  // 段階配信の待機中の人も含めて、条件に合う人へ一度に届ける
  d.waveQueue = [];
  d.nextWaveAt = 0;
  d.funnels.add(_funnel(s, e, e.targets.length, label));
  return sendTo(s, d, e.targets, again: true, kind: kind);
}

/// 完売にする。向かっている人には完売を知らせ、来店予定を取りやめてもらう（無駄足の防止）
Notice? markSoldOut(AppState s, Deal d, String who) {
  if (d.status != 'active') return null;
  d.status = 'soldout';
  final st = storeById(s, d.storeId);
  d.notSent += d.waveQueue.length;
  d.waveQueue = [];
  d.nextWaveAt = 0;
  var stopped = 0;
  for (final r in d.reactions) {
    if (!r.visited && r.visitAt > s.now) {
      r.visitAt = 0;
      r.buyAt = 0;
      stopped++;
    }
  }
  d.avoided += stopped;
  s.logs.insert(0, LogEntry(s.now, st.name, '${d.title} が完売（$who）→ 向かっていた$stopped人に完売を通知'));
  Notice? mine;
  for (final pid in kPersonas) {
    final app = s.mes[pid];
    if (app == null || !app.heading.contains(d.id) || app.visited.contains(d.id)) continue;
    d.avoided++;
    app.heading.remove(d.id);
    final others = s.deals.where((x) => x.storeId == d.storeId && x.live && x.id != d.id).toList();
    final n = Notice(
      memberId: pid,
      id: newId(s, 'N'),
      dealId: others.isEmpty ? d.id : others.first.id,
      storeId: d.storeId,
      kind: 'soldout',
      title: '完売しました｜${st.name}',
      body: others.isEmpty
          ? '${d.title}は完売しました。お越しいただく前にお知らせします。'
          : '${d.title}は完売しました。同じお店で${dealHeadline(others.first)}${others.length > 1 ? ' ほか${others.length}件' : ''}が値下げ中です。',
      at: s.now,
    );
    s.notices.insert(0, n);
    if (pid == s.meId) mine = n;
  }
  return mine;
}

/// キープ（15分の取り置き）。できなければ理由を返す
String? keep(AppState s, Deal d, String memberId) {
  if (!d.live || !d.isMikiri) return 'この値下げはキープできません';
  if (d.keeps.any((k) => k.memberId == memberId)) return 'すでにキープしています';
  if (s.deals.any((x) => x.keeps.any((k) => k.memberId == memberId))) return 'キープは1人1点までです';
  if (d.left == 0) return '残りがありません';
  d.keeps.add(Keep(memberId, s.now + kKeepMin * 60000));
  d.keptTotal++;
  // キープで残りが0になっても完売にはしない（期限切れで売場に戻るため）
  return null;
}

void releaseKeep(AppState s, Deal d, String memberId) => d.keeps.removeWhere((k) => k.memberId == memberId);

/// 間に合い予報
class Forecast {
  Forecast(this.arrival, this.ahead, this.verdict, this.label);
  final int arrival;

  /// 自分より先に着きそうな人数
  final int ahead;

  /// ok / tight / no / kept
  final String verdict;
  final String label;
}

Forecast forecast(AppState s, Deal d, Member m) {
  final st = storeById(s, d.storeId);
  final arrival = s.now + walkMin(distTo(m, st)) * 60000;
  if (d.keeps.any((k) => k.memberId == m.id)) return Forecast(arrival, 0, 'kept', 'キープ中なので確実に買えます');
  final ahead = d.reactions.where((r) => !r.visited && r.visitAt > s.now && r.buyAt > 0 && r.visitAt < arrival).length;
  final rest = d.left - ahead;
  if (!d.isMikiri) return Forecast(arrival, ahead, 'ok', 'タイムセール中は数量の制限なし');
  if (rest >= 2) return Forecast(arrival, ahead, 'ok', '間に合いそう');
  if (rest == 1) return Forecast(arrival, ahead, 'tight', 'ぎりぎり（残り1点になりそう）');
  return Forecast(arrival, ahead, 'no', '売り切れの可能性が高い');
}

/// 売れ残りの予測（終了時刻に残りそうな数）
int projectedLeft(AppState s, Deal d) {
  if (!d.isMikiri || !d.live) return 0;
  final elapsed = ((s.now - d.startAt) / 60000).clamp(10, 100000).toDouble();
  final remain = ((d.endAt - s.now) / 60000).clamp(0, 100000).toDouble();
  final pending = d.reactions.where((r) => !r.bought && r.buyAt > 0 && r.buyAt <= d.endAt).length;
  final rate = d.sold / elapsed;
  final p = d.left - pending - rate * remain;
  return p <= 0 ? 0 : p.round();
}

/// 他の会員の反応（開封・来店・購入）を予定する。会員と値下げごとに決まった乱数を使う
Reaction scheduleReaction(AppState s, Deal d, Member m) {
  final rnd = Random(Object.hash(m.id, d.id, d.funnels.length));
  final st = storeById(s, d.storeId);
  final dist = distTo(m, st);
  final openAt = rnd.nextDouble() < .62 ? s.now + ((6 + rnd.nextDouble() * 80) * 1000).round() : 0;
  var visitAt = 0;
  var buyAt = 0;
  final pVisit = (0.55 * (1 - dist / 2600)).clamp(0.08, 0.6);
  if (openAt > 0 && rnd.nextDouble() < pVisit) {
    visitAt = openAt + ((walkMin(dist) + 1 + rnd.nextDouble() * 5) * 60000).round();
    if (rnd.nextDouble() < .8) buyAt = visitAt + ((1 + rnd.nextDouble() * 3) * 60000).round();
  }
  return Reaction(memberId: m.id, openAt: openAt, visitAt: visitAt, buyAt: buyAt);
}

/// 予定した反応のうち、時刻が来たものを反映する。M001 宛てのお知らせ（完売）を返す
List<Notice> processReactions(AppState s) {
  final out = <Notice>[];
  if (!s.reactionsOn) return out;
  for (final d in s.deals) {
    if (d.reactions.isEmpty) continue;
    final st = storeById(s, d.storeId);
    for (final r in d.reactions) {
      if (!r.opened && r.openAt > 0 && r.openAt <= s.now) {
        r.opened = true;
        d.opened++;
      }
      if (!r.visited && r.visitAt > 0 && r.visitAt <= s.now && r.visitAt <= d.endAt && d.status != 'canceled') {
        r.visited = true;
        d.visited++;
        final m = memberById(s, r.memberId);
        // 来店した会員は店舗の近くに移動する（ジオフェンスの入店検知）
        final a = (r.memberId.hashCode % 360) * pi / 180;
        m.x = st.x + cos(a) * 30;
        m.y = st.y + sin(a) * 30;
        m.locAge = 0;
      }
      if (!r.bought && r.buyAt > 0 && r.buyAt <= s.now && r.visited) {
        r.bought = true;
        // 購入した会員の一部が評価を付ける（模擬）
        if (r.memberId.hashCode % 3 == 0) {
          final st2 = storeById(s, d.storeId);
          if (r.memberId.hashCode % 17 == 0) {
            st2.bad++;
          } else {
            st2.good++;
          }
        }
        if (d.isMikiri) {
          if (d.status == 'active' && d.left > 0) {
            d.sold++;
            d.bought++;
            if (d.left == 0 && d.keeps.isEmpty) {
              final n = markSoldOut(s, d, '会員の購入');
              if (n != null) out.add(n);
            }
          }
        } else if (d.status == 'active') {
          d.bought++;
        }
      }
    }
  }
  return out;
}

/// 時刻の進行に伴う処理（予約配信の開始・終了・反応）。M001 宛てのお知らせを返す
List<Notice> onTime(AppState s) {
  final out = <Notice>[];
  for (final d in s.deals) {
    if (d.status == 'scheduled' && d.startAt <= s.now) {
      d.status = 'active';
      d.message = autoMessage(s, d);
      final n = deliver(s, d, label: '予約配信（開始時刻）');
      s.logs.insert(0, LogEntry(s.now, storeById(s, d.storeId).name, '${d.title} を開始・配信 ${d.funnels.last.sent}人'));
      if (n != null) out.add(n);
    }
    // キープの期限切れ
    final expired = d.keeps.where((k) => k.until <= s.now).toList();
    for (final k in expired) {
      d.keeps.remove(k);
      s.logs.insert(0, LogEntry(s.now, storeById(s, d.storeId).name, '${d.title} のキープ（${memberById(s, k.memberId).name}）が期限切れ → 売場に戻す'));
    }
    // 自動の段階値下げ
    if (d.live && d.autoAt > 0 && !d.autoDone && d.autoAt <= s.now) {
      d.autoDone = true;
      if (d.left > 0 && d.percent < d.autoPercent) {
        final n = applyRemark(s, d, d.autoPercent, label: '自動値下げ（${d.autoPercent}%引き）', kind: 'auto');
        s.logs.insert(0, LogEntry(s.now, storeById(s, d.storeId).name, '${d.title} を自動で${d.autoPercent}%引きに変更・再配信 ${d.funnels.last.sent}人'));
        if (n != null) out.add(n);
      }
    }
    // 段階配信の次の波
    if (d.live && d.waveQueue.isNotEmpty && d.nextWaveAt > 0 && d.nextWaveAt <= s.now) {
      final n = nextWave(s, d);
      if (n != null) out.add(n);
    }
    if ((d.status == 'active' || d.status == 'scheduled') && d.endAt <= s.now) {
      d.status = 'ended';
      d.notSent += d.waveQueue.length;
      d.waveQueue = [];
      s.logs.insert(0, LogEntry(s.now, storeById(s, d.storeId).name, '${dealHeadline(d)} の掲載を終了（${d.isMikiri ? '残り${d.left}点' : '時間終了'}）'));
    }
  }
  out.addAll(processReactions(s));
  return out;
}

/// この端末の会員の位置が変わったときのジオフェンス判定。入った店舗の値下げをまとめて通知する
List<Notice> geoCheck(AppState s) {
  final m = me(s);
  final out = <Notice>[];
  if (!m.loc) return out;
  for (final st in s.stores) {
    final d = distTo(m, st);
    final areaKey = st.id;
    final doorKey = '${st.id}@';
    final inArea = d <= st.radius;
    final atDoor = d <= kStoreDoor;
    // 入店（来店の計測）
    if (atDoor && !s.me.geoInside.contains(doorKey)) {
      s.me.geoInside.add(doorKey);
      for (final deal in s.deals.where((x) => x.storeId == st.id && x.sentTo.contains(s.meId))) {
        if (!s.me.visited.contains(deal.id) && (deal.live || deal.status == 'soldout')) {
          s.me.visited.add(deal.id);
          deal.visited++;
        }
      }
      s.logs.insert(0, LogEntry(s.now, 'ジオフェンス', '${m.name} が ${st.name} に入店'));
    } else if (!atDoor) {
      s.me.geoInside.remove(doorKey);
    }
    // 周辺エリアに入った
    if (inArea && !s.me.geoInside.contains(areaKey)) {
      s.me.geoInside.add(areaKey);
      if (!s.rules.geoEntry || !m.notif || !st.listed) continue;
      final cand = s.deals
          .where((x) => x.storeId == st.id && x.live && !x.sentTo.contains(s.meId) && x.toNear && m.cats.contains(x.cat))
          .toList();
      if (cand.isEmpty) continue;
      if (!inWindow(minOfDay(s.now), s.rules.sendFrom, s.rules.sendTo)) continue;
      if (!inWindow(minOfDay(s.now), m.fromMin, m.toMin)) continue;
      if (recvToday(s, m) >= s.rules.memberDailyCap) continue;
      countRecv(s, m);
      for (final x in cand) {
        x.sentTo.add(s.meId);
      }
      final first = cand.first;
      final n = Notice(
        memberId: s.meId,
        id: newId(s, 'N'),
        dealId: first.id,
        storeId: st.id,
        kind: 'geo',
        title: '${st.name}の近くです',
        body: cand.length == 1 ? '値下げ中：${dealHeadline(first)}（${leftLabel(s, first)}）' : '値下げ中が${cand.length}件：${dealHeadline(first)} ほか',
        at: s.now,
      );
      s.notices.insert(0, n);
      out.add(n);
      s.logs.insert(0, LogEntry(s.now, 'ジオフェンス', '${m.name} が ${st.name} の周辺エリアに入り、値下げ${cand.length}件を通知'));
    } else if (!inArea) {
      s.me.geoInside.remove(areaKey);
    }
  }
  return out;
}

/// アプリに表示する値下げ（掲載中の店舗・自分の位置から近い順）
List<Deal> visibleDeals(AppState s) {
  final m = me(s);
  final list = s.deals.where((d) => (d.status == 'active' || d.status == 'soldout' || d.status == 'scheduled') && storeById(s, d.storeId).listed).toList();
  list.sort((a, b) {
    final sa = a.status == 'active' ? 0 : (a.status == 'scheduled' ? 1 : 2);
    final sb = b.status == 'active' ? 0 : (b.status == 'scheduled' ? 1 : 2);
    if (sa != sb) return sa - sb;
    return distTo(m, storeById(s, a.storeId)).compareTo(distTo(m, storeById(s, b.storeId)));
  });
  return list;
}

/// 効果の集計
class Effect {
  int deals = 0;
  int sent = 0;
  int opened = 0;
  int visited = 0;
  int bought = 0;
  int sold = 0;
  int recovered = 0;
  int saved = 0;
  int leftover = 0;
  int avoided = 0;
  int notSent = 0;
  int kept = 0;
  double get openRate => sent == 0 ? 0 : opened / sent;
  double get visitRate => sent == 0 ? 0 : visited / sent;
}

Effect effectOf(Iterable<Deal> deals) {
  final e = Effect();
  for (final d in deals) {
    if (d.status == 'canceled') continue;
    e.deals++;
    e.sent += d.sentTo.length;
    e.opened += d.opened;
    e.visited += d.visited;
    e.bought += d.bought;
    e.avoided += d.avoided;
    e.notSent += d.notSent;
    e.kept += d.keptTotal;
    if (d.isMikiri) {
      e.sold += d.sold;
      e.recovered += d.sold * d.sale;
      e.saved += d.sold;
      if (d.status == 'ended') e.leftover += d.left;
    }
  }
  return e;
}

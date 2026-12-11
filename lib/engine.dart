import 'dart:math';

import 'models.dart';
import 'seed.dart';

/// 業務ロジック（画面から独立。テスト対象）
/// ジオフェンス判定・近隣会員の抽出・配信・反応の再現はすべてアプリ内の計算で行い、
/// 実際の位置情報・プッシュ通知・サーバーは使わない。

const int kStoreDoor = 80; // 入店とみなす距離（m）

Store storeById(AppState s, String id) => s.stores.firstWhere((e) => e.id == id, orElse: () => s.stores.first);
Member memberById(AppState s, String id) => s.members.firstWhere((e) => e.id == id, orElse: () => s.members.first);
Member me(AppState s) => memberById(s, kMeId);
Deal? dealById(AppState s, String id) {
  for (final d in s.deals) {
    if (d.id == id) return d;
  }
  return null;
}

double distXY(double ax, double ay, double bx, double by) => sqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by));
double distTo(Member m, Store st) => distXY(m.x, m.y, st.x, st.y);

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
  );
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
  if (m.id == kMeId) return s.now - m.locAt <= s.rules.locTtl * 60000;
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
  int area = 0;
  int stale = 0;
  int cat = 0;
  int time = 0;
  int cap = 0;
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
    if (!near && !fav) continue;
    if (near) e.near++;
    if (fav && !near) e.fav++;
    e.area++;
    if (!m.cats.contains(d.cat)) continue;
    e.cat++;
    if (!inWindow(nowMin, m.fromMin, m.toMin)) continue;
    e.time++;
    if (recvToday(s, m) >= s.rules.memberDailyCap) continue;
    e.cap++;
    e.targets.add(m.id);
  }
  return e;
}

/// 抽出した会員に即時配信する。この端末の会員（M001）宛てのお知らせを返す
Notice? deliver(AppState s, Deal d, {required String label, bool again = false}) {
  final e = extract(s, d, again: again);
  final sent = e.blocked.isEmpty ? e.targets : <String>[];
  d.funnels.add(Funnel(
    at: s.now,
    total: e.total,
    notif: e.notif,
    area: e.area,
    near: e.near,
    fav: e.fav,
    stale: e.stale,
    cat: e.cat,
    time: e.time,
    cap: e.cap,
    sent: sent.length,
    label: label,
    blocked: e.blocked,
  ));
  if (sent.isEmpty) return null;
  s.storeSent[storeSentKey(s, d.storeId)] = storeSentToday(s, d.storeId) + 1;
  Notice? mine;
  final st = storeById(s, d.storeId);
  for (final id in sent) {
    final m = memberById(s, id);
    countRecv(s, m);
    if (!d.sentTo.contains(id)) d.sentTo.add(id);
    if (id == kMeId) {
      mine = Notice(
        id: newId(s, 'N'),
        dealId: d.id,
        storeId: d.storeId,
        kind: again ? 'again' : 'deal',
        title: again ? 'さらに値下げ！${st.name}' : (d.isMikiri ? '値下げのお知らせ｜${st.name}' : 'タイムセール開始｜${st.name}'),
        body: d.message,
        at: s.now,
      );
      s.notices.insert(0, mine);
    } else if (!again || !d.reactions.any((r) => r.memberId == id)) {
      d.reactions.add(scheduleReaction(s, d, m));
    }
  }
  return mine;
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

/// 予定した反応のうち、時刻が来たものを反映する
void processReactions(AppState s) {
  if (!s.reactionsOn) return;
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
        if (d.isMikiri) {
          if (d.status == 'active' && d.left > 0) {
            d.sold++;
            d.bought++;
            if (d.left == 0) {
              d.status = 'soldout';
              s.logs.insert(0, LogEntry(s.now, st.name, '${d.title} が完売（会員の購入）'));
            }
          }
        } else if (d.status == 'active') {
          d.bought++;
        }
      }
    }
  }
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
    if ((d.status == 'active' || d.status == 'scheduled') && d.endAt <= s.now) {
      d.status = 'ended';
      s.logs.insert(0, LogEntry(s.now, storeById(s, d.storeId).name, '${dealHeadline(d)} の掲載を終了（${d.isMikiri ? '残り${d.left}点' : '時間終了'}）'));
    }
  }
  processReactions(s);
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
      for (final deal in s.deals.where((x) => x.storeId == st.id && x.sentTo.contains(kMeId))) {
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
          .where((x) => x.storeId == st.id && x.live && !x.sentTo.contains(kMeId) && x.toNear && m.cats.contains(x.cat))
          .toList();
      if (cand.isEmpty) continue;
      if (!inWindow(minOfDay(s.now), s.rules.sendFrom, s.rules.sendTo)) continue;
      if (!inWindow(minOfDay(s.now), m.fromMin, m.toMin)) continue;
      if (recvToday(s, m) >= s.rules.memberDailyCap) continue;
      countRecv(s, m);
      for (final x in cand) {
        x.sentTo.add(kMeId);
      }
      final first = cand.first;
      final n = Notice(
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
    if (d.isMikiri) {
      e.sold += d.sold;
      e.recovered += d.sold * d.sale;
      e.saved += d.sold;
      if (d.status == 'ended') e.leftover += d.left;
    }
  }
  return e;
}

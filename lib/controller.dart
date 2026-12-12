import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'engine.dart';
import 'models.dart';
import 'repository.dart';
import 'seed.dart';

/// 画面からの操作と状態の管理。時計は1秒ごとに進み（速さは操作パネルで変更）、
/// そのたびに予約配信・終了・他の会員の反応・ジオフェンスを処理する。
class AppController extends ChangeNotifier {
  AppController(this.repo);
  final StateRepository repo;
  late AppState s;
  Timer? _timer;
  int _ticks = 0;
  bool _dirty = false;

  /// お客さまアプリに届いた通知（画面上部のバナーで表示する。OSの通知は使わない）
  final ValueNotifier<Notice?> push = ValueNotifier(null);
  final ValueNotifier<String?> toast = ValueNotifier(null);

  /// お客さまアプリで値下げの詳細を開く要求
  final ValueNotifier<String?> openDeal = ValueNotifier(null);

  Future<void> init({bool startClock = true}) async {
    s = await repo.load() ?? seedState();
    if (startClock) _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Member get meM => me(s);

  void _tick() {
    s.now += (1000 * s.speed).round();
    _afterTime();
    _ticks++;
    notifyListeners();
    if (_dirty || _ticks % 10 == 0) {
      _dirty = false;
      repo.save(s);
    }
  }

  void _afterTime() {
    for (final pid in kPersonas) {
      final pm = memberById(s, pid);
      if (pm.loc && !(s.mes[pid]?.locFrozen ?? false)) pm.locAt = s.now;
    }
    final before = s.deals.map((d) => '${d.id}${d.status}${d.opened}${d.visited}${d.sold}').join();
    final out = [...onTime(s), ...geoCheck(s)];
    final after = s.deals.map((d) => '${d.id}${d.status}${d.opened}${d.visited}${d.sold}').join();
    if (before != after || out.isNotEmpty) _dirty = true;
    for (final n in out) {
      _push(n);
    }
  }

  void _push(Notice n) {
    push.value = null;
    push.value = n;
  }

  void say(String t) {
    toast.value = null;
    toast.value = t;
  }

  void log(String who, String text) => s.logs.insert(0, LogEntry(s.now, who, text));

  void commit() {
    notifyListeners();
    repo.save(s);
  }

  // ───────────── 時間・位置（操作パネル） ─────────────

  void advance(int minutes) {
    // 1分ずつ進めて、途中の予約配信や反応を取りこぼさない
    for (var i = 0; i < minutes; i++) {
      s.now += 60000;
      _afterTime();
    }
    log('操作パネル', '時刻を$minutes分進めた');
    commit();
  }

  void setSpeed(double v) {
    s.speed = v;
    commit();
  }

  void moveMe(double x, double y, {String? label}) {
    final m = meM;
    m.x = x.clamp(20, 2980).toDouble();
    m.y = y.clamp(20, 2380).toDouble();
    if (m.loc && !s.me.locFrozen) m.locAt = s.now;
    if (label != null) log('操作パネル', '自分の位置を「$label」に移動');
    for (final n in geoCheck(s)) {
      _push(n);
    }
    commit();
  }

  void setLocFrozen(bool v) {
    s.me.locFrozen = v;
    log('操作パネル', v ? '位置情報の更新を停止' : '位置情報の更新を再開');
    commit();
  }

  void setReactions(bool v) {
    s.reactionsOn = v;
    commit();
  }

  void scatterOthers() {
    final seed = s.now % 1000;
    for (final m in s.members) {
      if (isPersona(m.id)) continue;
      final h = Object.hash(m.id, seed);
      final st = s.stores[h.abs() % s.stores.length];
      final ang = (h.abs() % 360) * 3.14159 / 180;
      final r = 100 + (h.abs() % 1500);
      m.x = (st.x + r * _cos(ang)).clamp(40, 2960).toDouble();
      m.y = (st.y + r * _sin(ang)).clamp(40, 2360).toDouble();
      m.locAge = (h.abs() % 10 < 8) ? h.abs() % 25 : 40 + h.abs() % 100;
    }
    log('操作パネル', '他の会員の位置を入れ替えた');
    commit();
  }

  double _cos(double a) => math.cos(a);
  double _sin(double a) => math.sin(a);

  Future<void> reset(String scenario) async {
    s = seedState(scenario: scenario);
    push.value = null;
    await repo.save(s);
    notifyListeners();
    say('初期化しました');
  }

  // ───────────── モックのユーザー切替 ─────────────

  void switchPersona(String id) {
    s.meId = id;
    push.value = null;
    log('モック', 'お客さまアプリの会員を「${memberById(s, id).name}」に切替');
    commit();
  }

  void switchStaff(String id) {
    s.staffId = id;
    s.staffStore = {'S101': 'S1', 'S201': 'S2', 'S301': 'S3'}[id]!;
    log('モック', '店員アプリのユーザーを「${kStaff[id]}」に切替');
    commit();
  }

  void switchHq(bool on) {
    s.hqLogged = on;
    commit();
  }

  // ───────────── お客さまアプリ ─────────────

  void agree() {
    s.me.agreed = true;
    commit();
  }

  void answerLocation(bool allow) {
    s.me.locAsked = true;
    meM.loc = allow;
    if (allow) meM.locAt = s.now;
    commit();
  }

  void answerNotif(bool allow) {
    s.me.notifAsked = true;
    meM.notif = allow;
    commit();
  }

  void finishSetup({required List<String> cats, required int distance, required List<String> fav}) {
    final m = meM;
    m.cats = cats;
    m.distance = distance;
    m.fav = fav;
    s.me.setupDone = true;
    s.me.loggedIn = true;
    log('お客さま', '${m.name} が受け取り設定を完了（${cats.join('・')}／${distLabel(distance.toDouble())}以内）');
    for (final n in geoCheck(s)) {
      _push(n);
    }
    commit();
  }

  void updatePrefs({List<String>? cats, int? distance, int? fromMin, int? toMin, bool? notif, bool? loc}) {
    final m = meM;
    if (cats != null) m.cats = cats;
    if (distance != null) m.distance = distance;
    if (fromMin != null) m.fromMin = fromMin;
    if (toMin != null) m.toMin = toMin;
    if (notif != null) m.notif = notif;
    if (loc != null) {
      m.loc = loc;
      if (loc) m.locAt = s.now;
    }
    commit();
  }

  void toggleFav(String storeId) {
    final m = meM;
    if (m.fav.contains(storeId)) {
      m.fav.remove(storeId);
      say('お気に入りから外しました');
    } else {
      m.fav.add(storeId);
      say('お気に入り店舗に登録しました。この店舗の値下げは距離に関係なく届きます');
    }
    commit();
  }

  void readNotice(Notice n) {
    n.read = true;
    markOpened(n.dealId);
    commit();
  }

  void readAll() {
    for (final n in myNotices(s)) {
      if (!n.read) {
        n.read = true;
        markOpened(n.dealId);
      }
    }
    commit();
  }

  void markOpened(String dealId) {
    final d = dealById(s, dealId);
    if (d == null) return;
    if (d.sentTo.contains(s.meId) && !s.me.opened.contains(dealId)) {
      s.me.opened.add(dealId);
      d.opened++;
    }
  }

  void toggleSaved(String dealId) {
    if (s.me.saved.contains(dealId)) {
      s.me.saved.remove(dealId);
    } else {
      s.me.saved.add(dealId);
      if (!s.me.heading.contains(dealId)) s.me.heading.add(dealId);
      say('「行きたい」に追加しました。完売したらすぐお知らせします');
    }
    commit();
  }

  /// 道案内の「到着」：自分の位置を店舗の入口へ移動する（実際の地図アプリは使わない）
  void arriveAt(String storeId) {
    final st = storeById(s, storeId);
    moveMe(st.x + 25, st.y + 35, label: '${st.name}（到着）');
  }

  void logout() {
    s.me.loggedIn = false;
    commit();
  }

  void login() {
    s.me.loggedIn = true;
    commit();
  }

  // ───────────── 店員アプリ ─────────────

  String? staffLogin(String id, String pin) {
    final name = kStaff[id.trim().toUpperCase()];
    if (name == null) return '従業員番号が見つかりません';
    if (pin != kStaffPin) return 'PINが違います';
    s.staffId = id.trim().toUpperCase();
    s.staffStore = {'S101': 'S1', 'S201': 'S2', 'S301': 'S3'}[s.staffId]!;
    log(name, '店員アプリにログイン');
    commit();
    return null;
  }

  void staffSwitchStore(String storeId) {
    s.staffStore = storeId;
    commit();
  }

  void staffLogout() {
    log(kStaff[s.staffId] ?? '店員', 'ログアウト');
    s.staffId = '';
    commit();
  }

  String get staffName => kStaff[s.staffId] ?? '店員';

  /// 登録前のプレビュー用（IDを消費しない）
  Deal draft({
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
    String message = '',
    bool photo = false,
    bool wave = true,
    int autoAt = 0,
    int autoPercent = 50,
  }) {
    final d = Deal(
      id: 'draft',
      storeId: s.staffStore,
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
      staff: s.staffId,
      status: startAt > s.now ? 'scheduled' : 'active',
      photo: photo,
    );
    d.wave = wave;
    d.autoAt = autoAt;
    d.autoPercent = autoPercent;
    if (d.message.isEmpty) d.message = autoMessage(s, d);
    return d;
  }

  /// 登録して配信（開始時刻が先ならタイムセールの予約）
  Deal register(Deal draft) {
    final d = newDeal(
      s,
      storeId: draft.storeId,
      kind: draft.kind,
      title: draft.title,
      cat: draft.cat,
      jan: draft.jan,
      price: draft.price,
      sale: draft.sale,
      percent: draft.percent,
      qty: draft.qty,
      startAt: draft.startAt,
      endAt: draft.endAt,
      radius: draft.radius,
      toNear: draft.toNear,
      toFav: draft.toFav,
      message: draft.message,
      staff: draft.staff,
      photo: draft.photo,
    );
    d.wave = draft.wave;
    d.autoAt = draft.autoAt;
    d.autoPercent = draft.autoPercent;
    s.deals.add(d);
    final st = storeById(s, d.storeId);
    st.hist[DateTime.fromMillisecondsSinceEpoch(s.now).hour]++;
    if (d.status == 'active') {
      final n = deliver(s, d, label: '登録時の配信');
      final f = d.funnels.last;
      log(staffName, '${dealHeadline(d)} を登録 → ${f.blocked.isEmpty ? '近隣会員${f.sent}人に即時配信' : f.blocked}');
      if (n != null) _push(n);
    } else {
      log(staffName, '${d.title} を予約（${hm(d.startAt)}開始・${st.name}）');
    }
    commit();
    return d;
  }

  /// 販売を記録（レジ・売場）。会員証を読み取った場合はこの端末の会員の購入として記録（キープ分を受け渡す）
  void recordSale(Deal d, int qty, {bool withMember = false}) {
    if (d.isMikiri) {
      var fromKeep = 0;
      if (withMember && d.keeps.any((k) => k.memberId == s.meId)) {
        releaseKeep(s, d, s.meId);
        fromKeep = 1;
      }
      final n = qty > d.left ? d.left : qty;
      d.sold += n;
      if (withMember) {
        if (d.sentTo.contains(s.meId)) d.bought += n;
        s.me.heading.remove(d.id);
        s.me.purchases.insert(0, Purchase(at: s.now, dealId: d.id, name: d.title, storeId: d.storeId, qty: n, price: d.price, sale: d.sale));
      }
      log(staffName, '${d.title} 販売 $n点${withMember ? '（会員証あり${fromKeep > 0 ? '・キープ分を受け渡し' : ''}）' : ''}・残り${d.left}点');
      if (d.left == 0 && d.keeps.isEmpty) {
        final nn = markSoldOut(s, d, '店頭で販売');
        if (nn != null) _push(nn);
      }
    } else {
      d.bought += qty;
      if (withMember) {
        s.me.purchases.insert(0, Purchase(at: s.now, dealId: d.id, name: d.title, storeId: d.storeId, qty: qty, price: 0, sale: 0));
      }
      log(staffName, '${d.title} 対象品の販売 $qty点${withMember ? '（会員証あり）' : ''}');
    }
    commit();
  }

  /// さらに値下げして再配信
  void remarkdown(Deal d, int percent) {
    final n = applyRemark(s, d, percent, label: 'さらに値下げ（${d.extra + 1}回目）');
    final f = d.funnels.last;
    log(staffName, '${d.title} を$percent%引きに変更 → ${f.blocked.isEmpty ? '${f.sent}人に再配信' : f.blocked}');
    if (n != null) _push(n);
    commit();
  }

  /// 段階配信の次の波を今すぐ送る
  void sendNextWave(Deal d) {
    final n = nextWave(s, d, manual: true);
    if (n != null) _push(n);
    say(d.waveNo > 1 ? '第${d.waveNo}波を配信しました' : '追加で送れる会員がいません');
    commit();
  }

  // ───────────── キープ・向かっている ─────────────

  void keepDeal(Deal d) {
    final err = keep(s, d, s.meId);
    if (err != null) {
      say(err);
      return;
    }
    if (!s.me.heading.contains(d.id)) s.me.heading.add(d.id);
    log('お客さま', '${meM.name} が ${d.title} をキープ（${hm(s.now + kKeepMin * 60000)}まで）');
    say('$kKeepMin分キープしました。レジで会員証をご提示ください');
    commit();
  }

  void cancelKeep(Deal d) {
    releaseKeep(s, d, s.meId);
    log('お客さま', '${meM.name} が ${d.title} のキープを取り消し');
    commit();
  }

  void setHeading(String dealId, bool on) {
    if (on && !s.me.heading.contains(dealId)) s.me.heading.add(dealId);
    if (!on) s.me.heading.remove(dealId);
    commit();
  }

  void setCommute(bool on) {
    final m = meM;
    m.commute = on;
    log('お客さま', on ? '帰り道モードをオン（会社→自宅・${minLabel(m.commFrom)}〜${minLabel(m.commTo)}）' : '帰り道モードをオフ');
    commit();
  }

  /// ほしいものアラートの言葉を追加・削除
  void addWatch(String w) {
    final t = w.trim();
    if (t.isEmpty || meM.watch.contains(t)) return;
    meM.watch.add(t);
    log('お客さま', 'ほしいものアラートに「$t」を追加');
    commit();
  }

  void removeWatch(String w) {
    meM.watch.remove(w);
    commit();
  }

  /// 避けたい原材料の切り替え
  void toggleAvoid(String a) {
    if (!meM.avoid.remove(a)) meM.avoid.add(a);
    commit();
  }

  /// 購入後の評価
  void rate(Purchase p, int rating, List<String> tags) {
    ratePurchase(s, p, rating, tags);
    log('お客さま', '${p.name} を評価：${rating == 1 ? '満足' : '不満'}${tags.isEmpty ? '' : '（${tags.join('・')}）'}');
    say('評価を送信しました。お店に届きます');
    commit();
  }

  void setMinPercent(int v) {
    s.rules.minPercent = v;
    log('本部', '値引き率の下限を$v%に変更');
    commit();
  }

  void setCommuteTime(int from, int to) {
    meM.commFrom = from;
    meM.commTo = to;
    commit();
  }

  void extend(Deal d, int minutes) {
    final st = storeById(s, d.storeId);
    final limit = closeAt(s, st);
    d.endAt = (d.endAt + minutes * 60000) > limit ? limit : d.endAt + minutes * 60000;
    if (d.status == 'ended' && d.endAt > s.now) d.status = d.left > 0 || !d.isMikiri ? 'active' : 'soldout';
    log(staffName, '${d.title} の終了を${hm(d.endAt)}に変更');
    commit();
  }

  void endDeal(Deal d) {
    d.status = 'ended';
    d.endAt = s.now;
    log(staffName, '${dealHeadline(d)} を終了');
    commit();
  }

  void cancelDeal(Deal d) {
    d.status = 'canceled';
    log(staffName, '${dealHeadline(d)} を取り消し（アプリから非表示）');
    commit();
  }

  void addQty(Deal d, int n) {
    d.qty += n;
    if (d.status == 'soldout' && d.left > 0 && d.endAt > s.now) d.status = 'active';
    log(staffName, '${d.title} の数量を$n点追加（残り${d.left}点）');
    commit();
  }

  // ───────────── 本部Web ─────────────

  String? hqLogin(String id, String pw) {
    if (id.trim() != 'hq@demo.jp' || pw != 'demo1234') return 'IDまたはパスワードが違います';
    s.hqLogged = true;
    log('本部', '本部Webにログイン');
    commit();
    return null;
  }

  void hqLogout() {
    s.hqLogged = false;
    commit();
  }

  void saveRules(Rules r) {
    s.rules = r;
    log('本部', '配信ルールを変更（会員1日${r.memberDailyCap}通・店舗1日${r.storeDailyCap}回・${minLabel(r.sendFrom)}〜${minLabel(r.sendTo)}・位置${r.locTtl}分）');
    say('配信ルールを保存しました');
    commit();
  }

  void saveStore(Store st) {
    log('本部', '${st.name} の店舗情報を更新（ジオフェンス${st.radius}m・${minLabel(st.openMin)}〜${minLabel(st.closeMin)}・${st.listed ? '掲載' : '非掲載'}）');
    say('店舗情報を保存しました');
    commit();
  }
}

// データの定義（すべて架空の模擬データ。実際のサーバーには接続しない）

const List<String> kCats = ['惣菜・弁当', '生鮮', 'パン・日配', '医薬品・日用品', '化粧品'];

/// APPBOX「店舗情報」に相当する店舗データ。x・y は架空の町の座標（メートル）
class Store {
  Store({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    required this.x,
    required this.y,
    required this.radius,
    required this.openMin,
    required this.closeMin,
    this.listed = true,
  });
  final String id;
  String name;
  String address;
  String phone;
  double x;
  double y;

  /// ジオフェンスの半径（m）
  int radius;
  int openMin;
  int closeMin;

  /// アプリに掲載するか
  bool listed;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'address': address,
        'phone': phone,
        'x': x,
        'y': y,
        'radius': radius,
        'openMin': openMin,
        'closeMin': closeMin,
        'listed': listed,
      };
  factory Store.fromJson(Map<String, dynamic> j) => Store(
        id: j['id'] as String,
        name: j['name'] as String,
        address: j['address'] as String,
        phone: j['phone'] as String,
        x: (j['x'] as num).toDouble(),
        y: (j['y'] as num).toDouble(),
        radius: j['radius'] as int,
        openMin: j['openMin'] as int,
        closeMin: j['closeMin'] as int,
        listed: j['listed'] as bool? ?? true,
      );
}

class Product {
  const Product(this.jan, this.name, this.cat, this.price);
  final String jan;
  final String name;
  final String cat;
  final int price;
}

/// 来店・購入などの反応の予定（他の会員の動きを再現するため）
class Reaction {
  Reaction({required this.memberId, required this.openAt, required this.visitAt, required this.buyAt});
  final String memberId;
  int openAt;
  int visitAt; // 0 = 来店しない
  int buyAt; // 0 = 購入しない
  bool opened = false;
  bool visited = false;
  bool bought = false;

  Map<String, dynamic> toJson() => {'m': memberId, 'o': openAt, 'v': visitAt, 'b': buyAt, 'od': opened, 'vd': visited, 'bd': bought};
  factory Reaction.fromJson(Map<String, dynamic> j) {
    final r = Reaction(memberId: j['m'] as String, openAt: j['o'] as int, visitAt: j['v'] as int, buyAt: j['b'] as int);
    r.opened = j['od'] as bool;
    r.visited = j['vd'] as bool;
    r.bought = j['bd'] as bool;
    return r;
  }
}

/// 抽出の内訳（1回の配信ごと）
class Funnel {
  Funnel({
    required this.at,
    required this.total,
    required this.notif,
    required this.area,
    required this.near,
    required this.fav,
    required this.stale,
    required this.cat,
    required this.time,
    required this.cap,
    required this.sent,
    required this.label,
    this.blocked = '',
  });
  final int at;
  final int total;
  final int notif;
  final int area;
  final int near;
  final int fav;
  final int stale;
  final int cat;
  final int time;
  final int cap;
  final int sent;
  final String label;

  /// 配信しなかった理由（上限・停止時間帯など）。空なら配信した
  final String blocked;

  Map<String, dynamic> toJson() => {
        'at': at,
        'total': total,
        'notif': notif,
        'area': area,
        'near': near,
        'fav': fav,
        'stale': stale,
        'cat': cat,
        'time': time,
        'cap': cap,
        'sent': sent,
        'label': label,
        'blocked': blocked,
      };
  factory Funnel.fromJson(Map<String, dynamic> j) => Funnel(
        at: j['at'] as int,
        total: j['total'] as int,
        notif: j['notif'] as int,
        area: j['area'] as int,
        near: j['near'] as int,
        fav: j['fav'] as int,
        stale: j['stale'] as int,
        cat: j['cat'] as int,
        time: j['time'] as int,
        cap: j['cap'] as int,
        sent: j['sent'] as int,
        label: j['label'] as String,
        blocked: j['blocked'] as String? ?? '',
      );
}

/// 値下げ（見切り品・タイムセール）
class Deal {
  Deal({
    required this.id,
    required this.storeId,
    required this.kind,
    required this.title,
    required this.cat,
    required this.jan,
    required this.price,
    required this.sale,
    required this.percent,
    required this.qty,
    required this.createdAt,
    required this.startAt,
    required this.endAt,
    required this.radius,
    required this.toNear,
    required this.toFav,
    required this.message,
    required this.staff,
    required this.status,
    this.photo = false,
  });
  final String id;
  final String storeId;

  /// mikiri（見切り品）/ timesale（タイムセール）
  final String kind;
  String title;
  final String cat;
  final String jan;
  int price;
  int sale;

  /// タイムセールは ○%引き、見切り品は表示用の割引率
  int percent;
  int qty;
  int sold = 0;
  final int createdAt;
  int startAt;
  int endAt;
  int radius;
  bool toNear;
  bool toFav;
  String message;
  final String staff;

  /// scheduled / active / soldout / ended / canceled
  String status;
  bool photo;
  int extra = 0;
  List<String> sentTo = [];
  List<Funnel> funnels = [];
  List<Reaction> reactions = [];
  int opened = 0;
  int visited = 0;
  int bought = 0;

  bool get isMikiri => kind == 'mikiri';
  bool get live => status == 'active';
  int get left => qty - sold < 0 ? 0 : qty - sold;

  Map<String, dynamic> toJson() => {
        'id': id,
        'storeId': storeId,
        'kind': kind,
        'title': title,
        'cat': cat,
        'jan': jan,
        'price': price,
        'sale': sale,
        'percent': percent,
        'qty': qty,
        'sold': sold,
        'createdAt': createdAt,
        'startAt': startAt,
        'endAt': endAt,
        'radius': radius,
        'toNear': toNear,
        'toFav': toFav,
        'message': message,
        'staff': staff,
        'status': status,
        'photo': photo,
        'extra': extra,
        'sentTo': sentTo,
        'funnels': funnels.map((f) => f.toJson()).toList(),
        'reactions': reactions.map((r) => r.toJson()).toList(),
        'opened': opened,
        'visited': visited,
        'opened': opened,
        'bought': bought,
      };
  factory Deal.fromJson(Map<String, dynamic> j) {
    final d = Deal(
      id: j['id'] as String,
      storeId: j['storeId'] as String,
      kind: j['kind'] as String,
      title: j['title'] as String,
      cat: j['cat'] as String,
      jan: j['jan'] as String,
      price: j['price'] as int,
      sale: j['sale'] as int,
      percent: j['percent'] as int,
      qty: j['qty'] as int,
      createdAt: j['createdAt'] as int,
      startAt: j['startAt'] as int,
      endAt: j['endAt'] as int,
      radius: j['radius'] as int,
      toNear: j['toNear'] as bool,
      toFav: j['toFav'] as bool,
      message: j['message'] as String,
      staff: j['staff'] as String,
      status: j['status'] as String,
      photo: j['photo'] as bool? ?? false,
    );
    d.sold = j['sold'] as int;
    d.extra = j['extra'] as int? ?? 0;
    d.sentTo = (j['sentTo'] as List).cast<String>();
    d.funnels = (j['funnels'] as List).map((e) => Funnel.fromJson(e as Map<String, dynamic>)).toList();
    d.reactions = (j['reactions'] as List).map((e) => Reaction.fromJson(e as Map<String, dynamic>)).toList();
    d.opened = j['opened'] as int;
    d.visited = j['visited'] as int;
    d.bought = j['bought'] as int;
    return d;
  }
}

/// 会員（M001 は「この端末の会員」＝お客さまアプリを操作する人）
class Member {
  Member({
    required this.id,
    required this.name,
    required this.x,
    required this.y,
    required this.locAge,
    required this.notif,
    required this.loc,
    required this.cats,
    required this.distance,
    required this.fromMin,
    required this.toMin,
    required this.fav,
  });
  final String id;
  String name;
  double x;
  double y;

  /// 位置情報が最後に更新されてからの分数（他の会員用。M001 は locAt を使う）
  int locAge;
  int locAt = 0;
  bool notif;
  bool loc;
  List<String> cats;

  /// 受け取る距離（m）
  int distance;
  int fromMin;
  int toMin;
  List<String> fav;
  int recvCount = 0;
  String recvDay = '';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'x': x,
        'y': y,
        'locAge': locAge,
        'locAt': locAt,
        'notif': notif,
        'loc': loc,
        'cats': cats,
        'distance': distance,
        'fromMin': fromMin,
        'toMin': toMin,
        'fav': fav,
        'recvCount': recvCount,
        'recvDay': recvDay,
      };
  factory Member.fromJson(Map<String, dynamic> j) {
    final m = Member(
      id: j['id'] as String,
      name: j['name'] as String,
      x: (j['x'] as num).toDouble(),
      y: (j['y'] as num).toDouble(),
      locAge: j['locAge'] as int,
      notif: j['notif'] as bool,
      loc: j['loc'] as bool,
      cats: (j['cats'] as List).cast<String>(),
      distance: j['distance'] as int,
      fromMin: j['fromMin'] as int,
      toMin: j['toMin'] as int,
      fav: (j['fav'] as List).cast<String>(),
    );
    m.locAt = j['locAt'] as int? ?? 0;
    m.recvCount = j['recvCount'] as int? ?? 0;
    m.recvDay = j['recvDay'] as String? ?? '';
    return m;
  }
}

/// お客さまアプリに届いたお知らせ（プッシュ通知の履歴）
class Notice {
  Notice({required this.id, required this.dealId, required this.storeId, required this.kind, required this.title, required this.body, required this.at});
  final String id;
  final String dealId;
  final String storeId;

  /// deal（値下げ）/ again（さらに値下げ）/ geo（入店時）/ info
  final String kind;
  final String title;
  final String body;
  final int at;
  bool read = false;

  Map<String, dynamic> toJson() => {'id': id, 'dealId': dealId, 'storeId': storeId, 'kind': kind, 'title': title, 'body': body, 'at': at, 'read': read};
  factory Notice.fromJson(Map<String, dynamic> j) {
    final n = Notice(
      id: j['id'] as String,
      dealId: j['dealId'] as String,
      storeId: j['storeId'] as String,
      kind: j['kind'] as String,
      title: j['title'] as String,
      body: j['body'] as String,
      at: j['at'] as int,
    );
    n.read = j['read'] as bool;
    return n;
  }
}

class Purchase {
  Purchase({required this.at, required this.dealId, required this.name, required this.storeId, required this.qty, required this.price, required this.sale});
  final int at;
  final String dealId;
  final String name;
  final String storeId;
  final int qty;
  final int price;
  final int sale;
  Map<String, dynamic> toJson() => {'at': at, 'dealId': dealId, 'name': name, 'storeId': storeId, 'qty': qty, 'price': price, 'sale': sale};
  factory Purchase.fromJson(Map<String, dynamic> j) => Purchase(
        at: j['at'] as int,
        dealId: j['dealId'] as String,
        name: j['name'] as String,
        storeId: j['storeId'] as String,
        qty: j['qty'] as int,
        price: j['price'] as int,
        sale: j['sale'] as int,
      );
}

class LogEntry {
  LogEntry(this.at, this.who, this.text);
  final int at;
  final String who;
  final String text;
  Map<String, dynamic> toJson() => {'at': at, 'who': who, 'text': text};
  factory LogEntry.fromJson(Map<String, dynamic> j) => LogEntry(j['at'] as int, j['who'] as String, j['text'] as String);
}

/// 本部で決める配信ルール
class Rules {
  int memberDailyCap = 3;
  int storeDailyCap = 6;
  int sendFrom = 8 * 60;
  int sendTo = 21 * 60;
  int locTtl = 30;
  int defaultRadius = 1000;
  bool geoEntry = true;

  Map<String, dynamic> toJson() => {
        'memberDailyCap': memberDailyCap,
        'storeDailyCap': storeDailyCap,
        'sendFrom': sendFrom,
        'sendTo': sendTo,
        'locTtl': locTtl,
        'defaultRadius': defaultRadius,
        'geoEntry': geoEntry,
      };
  static Rules fromJson(Map<String, dynamic> j) {
    final r = Rules();
    r.memberDailyCap = j['memberDailyCap'] as int;
    r.storeDailyCap = j['storeDailyCap'] as int;
    r.sendFrom = j['sendFrom'] as int;
    r.sendTo = j['sendTo'] as int;
    r.locTtl = j['locTtl'] as int;
    r.defaultRadius = j['defaultRadius'] as int;
    r.geoEntry = j['geoEntry'] as bool? ?? true;
    return r;
  }
}

/// お客さまアプリ（この端末）の状態
class MyApp {
  bool agreed = false;
  bool locAsked = false;
  bool notifAsked = false;
  bool setupDone = false;
  bool loggedIn = false;

  /// 位置情報の更新を止める（電波の悪い場所・アプリを長く開いていない状態の再現）
  bool locFrozen = false;
  List<String> geoInside = [];
  List<String> saved = [];
  List<String> visited = [];
  List<String> opened = [];
  List<Purchase> purchases = [];

  Map<String, dynamic> toJson() => {
        'agreed': agreed,
        'locAsked': locAsked,
        'notifAsked': notifAsked,
        'setupDone': setupDone,
        'loggedIn': loggedIn,
        'locFrozen': locFrozen,
        'geoInside': geoInside,
        'saved': saved,
        'visited': visited,
        'opened': opened,
        'purchases': purchases.map((p) => p.toJson()).toList(),
      };
  static MyApp fromJson(Map<String, dynamic> j) {
    final a = MyApp();
    a.agreed = j['agreed'] as bool;
    a.locAsked = j['locAsked'] as bool;
    a.notifAsked = j['notifAsked'] as bool;
    a.setupDone = j['setupDone'] as bool;
    a.loggedIn = j['loggedIn'] as bool? ?? false;
    a.locFrozen = j['locFrozen'] as bool? ?? false;
    a.geoInside = (j['geoInside'] as List).cast<String>();
    a.saved = (j['saved'] as List).cast<String>();
    a.visited = (j['visited'] as List? ?? []).cast<String>();
    a.opened = (j['opened'] as List? ?? []).cast<String>();
    a.purchases = (j['purchases'] as List).map((e) => Purchase.fromJson(e as Map<String, dynamic>)).toList();
    return a;
  }
}

class AppState {
  AppState({
    required this.now,
    required this.stores,
    required this.members,
    required this.deals,
  });
  static const int version = 1;
  int now;
  double speed = 1;
  bool reactionsOn = true;
  List<Store> stores;
  List<Member> members;
  List<Deal> deals;
  List<Notice> notices = [];
  List<LogEntry> logs = [];
  Rules rules = Rules();
  MyApp me = MyApp();

  /// 店舗ごと・日ごとの配信回数（キー：店舗ID|yyyymmdd）
  Map<String, int> storeSent = {};
  String staffId = '';
  String staffStore = '';
  bool hqLogged = false;
  int seq = 100;

  Map<String, dynamic> toJson() => {
        'v': version,
        'now': now,
        'speed': speed,
        'reactionsOn': reactionsOn,
        'stores': stores.map((e) => e.toJson()).toList(),
        'members': members.map((e) => e.toJson()).toList(),
        'deals': deals.map((e) => e.toJson()).toList(),
        'notices': notices.map((e) => e.toJson()).toList(),
        'logs': logs.map((e) => e.toJson()).toList(),
        'rules': rules.toJson(),
        'me': me.toJson(),
        'storeSent': storeSent,
        'staffId': staffId,
        'staffStore': staffStore,
        'hqLogged': hqLogged,
        'seq': seq,
      };

  static AppState fromJson(Map<String, dynamic> j) {
    final s = AppState(
      now: j['now'] as int,
      stores: (j['stores'] as List).map((e) => Store.fromJson(e as Map<String, dynamic>)).toList(),
      members: (j['members'] as List).map((e) => Member.fromJson(e as Map<String, dynamic>)).toList(),
      deals: (j['deals'] as List).map((e) => Deal.fromJson(e as Map<String, dynamic>)).toList(),
    );
    s.speed = (j['speed'] as num).toDouble();
    s.reactionsOn = j['reactionsOn'] as bool? ?? true;
    s.notices = (j['notices'] as List).map((e) => Notice.fromJson(e as Map<String, dynamic>)).toList();
    s.logs = (j['logs'] as List).map((e) => LogEntry.fromJson(e as Map<String, dynamic>)).toList();
    s.rules = Rules.fromJson(j['rules'] as Map<String, dynamic>);
    s.me = MyApp.fromJson(j['me'] as Map<String, dynamic>);
    s.storeSent = (j['storeSent'] as Map).map((k, v) => MapEntry(k as String, v as int));
    s.staffId = j['staffId'] as String? ?? '';
    s.staffStore = j['staffStore'] as String? ?? '';
    s.hqLogged = j['hqLogged'] as bool? ?? false;
    s.seq = j['seq'] as int? ?? 100;
    return s;
  }
}

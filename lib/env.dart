/// 環境の切り替え（モック・本番をビルド時の設定で切り替える）
///
/// flutter build ... --dart-define=APP_ENV=mock
class Env {
  /// mock / staging / prod
  static const String appEnv = String.fromEnvironment('APP_ENV', defaultValue: 'mock');

  /// モック用の機能（操作パネル・画面切替・モック表示）を含めるか。const なので本番ビルドでは取り除かれる
  static const bool isMock = appEnv == 'mock';
}

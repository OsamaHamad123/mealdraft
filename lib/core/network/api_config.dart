/// Where the server is. Set with `--dart-define-from-file=config/...json`.
/// Without it the app runs in sample mode and needs no internet.
abstract final class ApiConfig {
  static const url = String.fromEnvironment('API_URL');
  static const publicKey = String.fromEnvironment('API_KEY');

  static const bool isSet = url != '' && publicKey != '';
}

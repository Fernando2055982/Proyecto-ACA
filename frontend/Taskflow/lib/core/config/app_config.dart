import 'package:taskflow_front/core/cons/app_constants.dart';

class AppConfig {
  AppConfig._();

  static const String appName = AppConstants.appName;
  static const String appVersion = AppConstants.appVersion;

  static String get apiBaseUrl {
    return const String.fromEnvironment('API_BASE_URL',
        defaultValue: 'http://146.190.62.154/api');
  }

  static Duration get requestTimeout => const Duration(seconds: 30);
}

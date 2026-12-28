class ApiConstants {
  ApiConstants._();

  static const String loginEndpoint = '/auth/login';
  static const String meEndpoint = '/auth/me';
  static const String logoutEndpoint = '/auth/logout';

  static const String contentTypeJson = 'application/json';
  static const String headerAuthorization = 'Authorization';
  static const String headerContentType = 'Content-Type';
  static const String bearerPrefix = 'Bearer';
}

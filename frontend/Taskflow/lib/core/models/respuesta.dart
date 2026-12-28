class ApiResponse<T> {
  final bool ok;
  final T? data;
  final String? error;

  const ApiResponse._({required this.ok, this.data, this.error});

  factory ApiResponse.ok(T data) => ApiResponse._(ok: true, data: data);
  factory ApiResponse.error(String error) => ApiResponse._(ok: false, error: error);
}

class AppException implements Exception {
  final String message;
  final int? statusCode;

  AppException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

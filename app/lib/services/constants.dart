class AppConstants {
  AppConstants._();
  static const bool _isLocal = true; 
  static const String baseUrl = _isLocal
      ? 'http://localhost:3000'
      : 'https://backend-green-grass-3790.fly.dev';
}
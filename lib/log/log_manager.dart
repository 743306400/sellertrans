import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

class LogManager {
  static final Logger _logger = Logger(
    printer: PrettyPrinter(
      methodCount: 0,
      lineLength: 120,
      errorMethodCount: 5,
      colors: false,
    ),
  );

  static void debug(String message) {
    if (kDebugMode) print(message);
    _logger.d(message);
  }

  static void info(String message) => _logger.i(message);
  static void warning(String message) => _logger.w(message);

  static void error(String message, [dynamic error, StackTrace? stack]) {
    if (kDebugMode) print('ERROR: $message');
    _logger.e(message, error: error, stackTrace: stack);
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/utils/logger.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  await initializeDateFormatting('es_CL');

  FlutterError.onError = (details) {
    if (kReleaseMode) {
      appLogger.e('Flutter error',
          error: details.exception, stackTrace: details.stack);
    } else {
      FlutterError.presentError(details);
    }
  };

  runApp(const ProviderScope(child: PresupuestarioApp()));
}

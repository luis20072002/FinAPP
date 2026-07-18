import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Toda la app usa formato colombiano: $ 1.250.000 y fechas en español.
  Intl.defaultLocale = 'es_CO';
  await initializeDateFormatting('es_CO');
  runApp(const ProviderScope(child: FinApp()));
}

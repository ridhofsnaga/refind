import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'app.dart';
import 'services/supabase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Atur mode edge-to-edge dan status bar gelap agar serasi dengan tema Bold Dark ReFind
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Muat environment variables (.env) dan format tanggal lokal Indonesia
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // Tetap lanjut agar UI dapat memberi pesan bila konfigurasi .env belum lengkap
  }

  await initializeDateFormatting('id_ID', null);
  await SupabaseService.initialize();

  runApp(const ReFindApp());
}

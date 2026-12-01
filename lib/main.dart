import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/chompclock_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://fchjeqocrllcfylqdrwm.supabase.co',
    publishableKey: 'sb_publishable_yn1P6zuNS-pWmxOZx_Wo6g_4-OQtT0L',
  );

  runApp(const ChompClockApp());
}

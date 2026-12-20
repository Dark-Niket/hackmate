import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hackmate/app.dart';
import 'package:hackmate/data/supabase_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initSupabase();
  runApp(
    const ProviderScope(
      child: HackMateApp(),
    ),
  );
}

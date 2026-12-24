import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/app_config.dart';

/// Initialized Supabase client. Call [initSupabase] before [runApp].
final SupabaseClient supabase = Supabase.instance.client;

/// Initializes the Supabase Flutter client. Must be called before [runApp]
/// and before any repository or provider that depends on [supabase].
Future<void> initSupabase() async {
  AppConfig.validate();
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabasePublishableKey,
  );
}

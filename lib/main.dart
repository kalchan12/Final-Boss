import 'package:final_boss/app.dart';
import 'package:final_boss/core/supabase/client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseBootstrap.initializeIfConfigured();

  runApp(const ProviderScope(child: FinalBossApp()));
}

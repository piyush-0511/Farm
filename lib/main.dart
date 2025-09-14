import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth/login_page.dart';
// import 'community_list_placeholder.dart';
import 'community/community_list_page.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://uezozemoslqcalxyamdz.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InVlem96ZW1vc2xxY2FseHlhbWR6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTc4MzYzMzMsImV4cCI6MjA3MzQxMjMzM30.L6ZL8mB_vbt0T886wHaMI3tKWRyF9vZWaEGnCAwm2kQ',
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Farmers Community',
      theme: ThemeData.dark(),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final session = Supabase.instance.client.auth.currentSession;

    if (session != null) {
      return const CommunityListPage();
    } else {
      return const LoginPage();
    }
  }
}

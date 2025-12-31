import 'package:flutter/material.dart';
import 'core/storage.dart';
import 'pages/home_page.dart';
import 'pages/login_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final token = await SecureStore.getToken();
  runApp(MyApp(isLoggedIn: token != null && token.isNotEmpty));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;
  const MyApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SehatNafas',
      theme: ThemeData(useMaterial3: true),
      home: isLoggedIn ? const HomePage() : const LoginPage(),
    );
  }
}

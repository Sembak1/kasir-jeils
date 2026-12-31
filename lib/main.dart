import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/splash_screen.dart';
import 'utils/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: AppColors.jeilBlue,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const KasirJeilsApp());
}

class KasirJeilsApp extends StatelessWidget {
  const KasirJeilsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Kasir Jeil's",
      debugShowCheckedModeBanner: false,
      theme: buildKasirJeilsTheme(),
      home: const SplashScreen(),
    );
  }
}

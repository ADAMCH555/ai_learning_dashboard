import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/learning_provider.dart';
import 'screens/main_navigation_screen.dart';
import 'theme/app_palette.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => LearningProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Learning Dashboard',
      debugShowCheckedModeBanner: false,
      theme: AppPalette.theme(Brightness.light),
      darkTheme: AppPalette.theme(Brightness.dark),
      home: const MainNavigationScreen(),
    );
  }
}

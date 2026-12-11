import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'session_gate.dart';

class AutoWaveApp extends StatelessWidget {
  const AutoWaveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AutoWave',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const SessionGate(),
    );
  }
}

import 'package:flutter/material.dart';

class LostlyApp extends StatelessWidget {
  const LostlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lostly',
      debugShowCheckedModeBanner: false,
      home: const Scaffold(body: Center(child: Text('Welcome to Lostly'))),
    );
  }
}

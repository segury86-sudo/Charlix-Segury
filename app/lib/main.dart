import 'package:flutter/material.dart';

void main() => runApp(const SeguryApp());

class SeguryApp extends StatelessWidget {
  const SeguryApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Charlix Segury',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const Bienvenida(),
    );
  }
}

class Bienvenida extends StatelessWidget {
  const Bienvenida({super.key});
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_outline, size: 80),
            SizedBox(height: 16),
            Text('Charlix Segury', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('Creado por José Pedro Farias Ibarra'),
          ],
        ),
      ),
    );
  }
}

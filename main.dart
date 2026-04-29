import 'dart:async';
import 'dart:isolate';
import 'package:flutter/material.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Hilos Flutter',
    theme: ThemeData(useMaterial3: true),
    home: const ThreadScreen(),
  );
}

class ThreadScreen extends StatefulWidget {
  const ThreadScreen({super.key});
  @override
  State<ThreadScreen> createState() => _ThreadScreenState();
}

class _ThreadScreenState extends State<ThreadScreen> {
  int _counter = 0;
  bool _isRunning = false;
  bool _isDone = false;

  // ─── Opción A: con Isolate (hilo verdadero) ───
  Isolate? _isolate;
  ReceivePort? _receivePort;

  Future<void> _startIsolate() async {
    setState(() {
      _isRunning = true;
      _isDone = false;
    });

    _receivePort = ReceivePort();
    _isolate = await Isolate.spawn(_countWorker, _receivePort!.sendPort);

    _receivePort!.listen((message) {
      setState(() => _counter = message as int);

      if (_counter >= 100) {
        setState(() {
          _isRunning = false;
          _isDone = true;
        });
        _receivePort!.close();
        _isolate?.kill(priority: Isolate.immediate);
      }
    });
  }

  // Esta función corre en el Isolate (hilo separado)
  static void _countWorker(SendPort sendPort) async {
    for (int i = 1; i <= 100; i++) {
      await Future.delayed(const Duration(milliseconds: 50));
      sendPort.send(i);
    }
  }

  // ─── Opción B: con Stream (async en hilo principal) ───
  StreamSubscription? _subscription;

  Stream<int> _countStream() async* {
    for (int i = 1; i <= 100; i++) {
      await Future.delayed(const Duration(milliseconds: 50));
      yield i;
    }
  }

  void _startStream() {
    setState(() {
      _isRunning = true;
      _isDone = false;
      _counter = 0;
    });

    _subscription = _countStream().listen((value) {
      setState(() => _counter = value);

      if (value >= 100) {
        setState(() {
          _isRunning = false;
          _isDone = true;
        });
        _subscription?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _receivePort?.close();
    _isolate?.kill();
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hilo y Multihilo')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Contador visual
            Text(
              '$_counter',
              style: const TextStyle(fontSize: 72, fontWeight: FontWeight.w300),
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: _counter / 100),
            const SizedBox(height: 40),

            // Botón 1: Iniciar hilo
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isRunning
                    ? null
                    : () {
                        setState(() => _counter = 0);
                        _startIsolate(); // o _startStream()
                      },
                icon: const Icon(Icons.play_arrow),
                label: const Text('Iniciar hilo (0 → 100)'),
              ),
            ),
            const SizedBox(height: 16),

            // Botón 2: Se habilita al llegar a 100
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isDone
                    ? () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('¡Hilo completado!')),
                        );
                      }
                    : null,
                icon: const Icon(Icons.check_circle),
                label: const Text('Tarea completada ✓'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'app.dart';
import 'data/demo_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  DemoRepository.instance.ensureSeeded();
  runApp(const App());
}

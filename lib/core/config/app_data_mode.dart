import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppDataMode { demo, online }

final appDataModeProvider = Provider<AppDataMode>((ref) => AppDataMode.demo);

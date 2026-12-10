import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'bloc/scan_bloc.dart';
import 'theme/app_theme.dart';
import 'ui/scan_page.dart';

void main() {
  runApp(const CourierOcrApp());
}

class CourierOcrApp extends StatelessWidget {
  const CourierOcrApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ScanBloc(),
      child: MaterialApp(
        title: 'Courier Label Scanner',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        home: const ScanPage(),
      ),
    );
  }
}

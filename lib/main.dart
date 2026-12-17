// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/library_provider.dart';
import 'repositories/library_repository.dart';
import 'router/app_router.dart';
import 'theme/theme.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await pdfrxFlutterInitialize();
  runApp(const ScoreFolioApp()); // remplace par ton widget racine
}

class ScoreFolioApp extends StatefulWidget {
  const ScoreFolioApp({super.key});

  @override
  State<ScoreFolioApp> createState() => _ScoreFolioAppState();
}

class _ScoreFolioAppState extends State<ScoreFolioApp> {
  late final ThemeData _darkTheme = AppTheme.buildDarkTheme();
  late final ThemeData _lightTheme = AppTheme.buildLightTheme();

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider(create: (_) => LibraryRepository()),
        ChangeNotifierProvider(
          create: (ctx) =>
              LibraryProvider(repository: ctx.read<LibraryRepository>())
                ..loadLibrary(),
        ),
      ],
      child: Builder(
        builder: (context) {
          final isDark = context.select<LibraryProvider, bool>(
            (p) => p.isDarkTheme,
          );
          return MaterialApp.router(
            title: 'ScoreFolio',
            routerConfig: AppRouter.router,
            theme: _lightTheme,
            darkTheme: _darkTheme,
            themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
            localizationsDelegates: const [
              // ignore: deprecated_member_use
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              // ignore: deprecated_member_use
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('fr'),
              Locale('en'),
            ],
          );
        },
      ),
    );
  }
}

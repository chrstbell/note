import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart'
    show FlutterQuillLocalizations;
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';

import 'core/config.dart';
import 'core/theme.dart';
import 'data/app_controller.dart';
import 'l10n/gen/app_localizations.dart';
import 'ui/screens/auth_screen.dart';
import 'ui/screens/setup_screen.dart';
import 'ui/screens/shell.dart';

class NoteApp extends StatefulWidget {
  const NoteApp({super.key, required this.controller});

  final AppController controller;

  @override
  State<NoteApp> createState() => _NoteAppState();
}

class _NoteAppState extends State<NoteApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller.onAppResumed();
    }
  }

  Locale _resolveLocale(Locale? locale, Iterable<Locale> supported) {
    // Indonesian when the device is Indonesian; everything else falls back to
    // English.
    if (locale != null && locale.languageCode.toLowerCase() == 'id') {
      return const Locale('id');
    }
    return const Locale('en');
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppController>.value(
      value: widget.controller,
      child: Consumer<AppController>(
        builder: (context, controller, _) {
          return MaterialApp(
            title: 'Note',
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(Brightness.light),
            darkTheme: buildAppTheme(Brightness.dark),
            themeMode: controller.themeMode,
            localeResolutionCallback: _resolveLocale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              FlutterQuillLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en'), Locale('id')],
            // Screens without an AppBar (sign-in, Home, Settings, ...) draw
            // edge-to-edge, so set the status-bar icon colour from the theme
            // here instead of leaving it to the platform default.
            builder: (context, child) {
              final dark = Theme.of(context).brightness == Brightness.dark;
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: dark
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark,
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: _root(controller),
          );
        },
      ),
    );
  }

  Widget _root(AppController c) {
    if (c.initializing) return const _SplashScreen();
    if (!AppConfig.isConfigured) return const SetupScreen();
    if (c.user == null) return const AuthScreen();
    return const Shell();
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    return Scaffold(
      backgroundColor: nc.canvas,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(
                color: nc.lime,
                borderRadius: BorderRadius.circular(26),
              ),
              child: Icon(
                PhosphorIconsRegular.notePencil,
                size: 38,
                color: nc.onLime,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: nc.ink.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

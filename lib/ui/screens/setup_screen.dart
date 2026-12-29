import 'package:flutter/material.dart';
import 'package:phosphor_glyphs/phosphor_glyphs.dart';

import '../../core/config.dart';
import '../../core/theme.dart';

/// Shown when the app was built without Supabase / Google credentials.
class SetupScreen extends StatelessWidget {
  const SetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final nc = context.nc;
    final textTheme = Theme.of(context).textTheme;

    final missing = <String>[
      if (!AppConfig.hasSupabase) 'SUPABASE_URL, SUPABASE_ANON_KEY',
      if (!AppConfig.hasGoogle) 'GOOGLE_WEB_CLIENT_ID',
    ];

    return Scaffold(
      backgroundColor: nc.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: nc.lime,
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Icon(
                        PhosphorIconsRegular.wrench,
                        size: 34,
                        color: nc.onLime,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    l.authNotConfiguredTitle,
                    textAlign: TextAlign.center,
                    style: textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l.authNotConfiguredBody,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: nc.muted,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: nc.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: nc.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.setupMissingLabel,
                          style: textTheme.labelSmall?.copyWith(
                            color: nc.muted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          missing.join('\n'),
                          style: textTheme.bodySmall?.copyWith(
                            color: nc.ink,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

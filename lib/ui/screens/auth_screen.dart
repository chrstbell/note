import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phosphor_glyphs/phosphor_glyphs.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/app_controller.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';

/// Onboarding-style sign-in screen following the blue/lime moodboard: bold
/// ink headline with a lime-highlighted phrase, the line-art notebook
/// illustration, a sky-blue Google pill and a quiet local-first footnote.
class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final l = context.l;
    final nc = context.nc;
    final textTheme = Theme.of(context).textTheme;

    final media = MediaQuery.of(context);
    // Clear the status bar and any camera cutout with a comfortable gap. The
    // larger inset and the hard floor keep the NOTEE wordmark off the clock /
    // battery even on devices that report unusual or zero insets while
    // drawing edge-to-edge.
    final topInset = math.max(media.viewPadding.top, media.padding.top);
    final topPadding = math.max(topInset + 24, 52.0);
    final bottomPadding = math.max(media.viewPadding.bottom, 16.0) + 24;

    return Scaffold(
      backgroundColor: nc.canvas,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final minHeight = math.max(
            0.0,
            constraints.maxHeight - topPadding - bottomPadding,
          );
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(24, topPadding, 24, bottomPadding),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: NoteeWordmark(size: 19),
                      ),
                      const SizedBox(height: 18),

                      // Bold ink headline with the closing phrase highlighted, as
                      // in the onboarding reference.
                      _Headline(
                        prefix: l.onboardingHeadline,
                        highlight: l.onboardingHighlight,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        l.authSubtitle,
                        style: textTheme.bodyMedium?.copyWith(
                          color: nc.muted,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 4),

                      // Line-art notebook, pen and cup over a soft blue blob.
                      const StudyArt(height: 292),
                      const SizedBox(height: 2),

                      if (c.authError) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: nc.dangerSoft,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                PhosphorIconsRegular.warningCircle,
                                size: 18,
                                color: nc.danger,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  l.authError,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: nc.danger,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Single sign-in method: sky-blue pill with navy label.
                      Material(
                        color: nc.blue,
                        borderRadius: BorderRadius.circular(kPillRadius),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: c.signingIn ? null : () => c.signIn(),
                          child: SizedBox(
                            height: 58,
                            child: Center(
                              child: c.signingIn
                                  ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: nc.onBlue,
                                      ),
                                    )
                                  : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 28,
                                          height: 28,
                                          decoration: const BoxDecoration(
                                            color: Colors.white,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Center(
                                            child: GoogleLogo(size: 15),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          l.signInWithGoogle,
                                          style: textTheme.labelLarge?.copyWith(
                                            color: nc.onBlue,
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            PhosphorIconsRegular.cloudCheck,
                            size: 15,
                            color: nc.muted,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              l.authLocalNote,
                              textAlign: TextAlign.center,
                              style: textTheme.bodySmall?.copyWith(
                                color: nc.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Headline with an inline lime-highlighted closing phrase.
class _Headline extends StatelessWidget {
  const _Headline({required this.prefix, required this.highlight});

  final String prefix;
  final String highlight;

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    final base = Theme.of(context).textTheme.headlineMedium?.copyWith(
      fontSize: 33,
      fontWeight: FontWeight.w800,
      height: 1.18,
      letterSpacing: -0.8,
      color: nc.ink,
    );
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(text: '$prefix '),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
              decoration: BoxDecoration(
                color: nc.lime,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                highlight,
                style: base?.copyWith(height: 1.1, color: nc.onLime),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../game/ships.dart';
import '../services/links.dart';
import '../theme/palette.dart';
import '../theme/tokens.dart';
import '../ui/art_views.dart';
import '../ui/widgets.dart';

/// Boas-vindas com o aceite dos Termos e da Privacidade (exigido pelas lojas).
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _taps = <TapGestureRecognizer>[];

  @override
  void dispose() {
    for (final r in _taps) {
      r.dispose();
    }
    super.dispose();
  }

  List<InlineSpan> _legal(BuildContext context) {
    final t = context.t;
    final lang = context.profile.language ?? 'en';
    final link = AppType.caption.copyWith(color: Palette.primary, decoration: TextDecoration.underline);
    final parts = t.legal.split(RegExp(r'(\{terms\}|\{privacy\})'));
    final tokens = RegExp(r'\{terms\}|\{privacy\}').allMatches(t.legal).map((m) => m.group(0)).toList();
    final spans = <InlineSpan>[];
    for (var i = 0; i < parts.length; i++) {
      spans.add(TextSpan(text: parts[i]));
      if (i < tokens.length) {
        final isTerms = tokens[i] == '{terms}';
        final r = TapGestureRecognizer()..onTap = () => Links.open(isTerms ? Links.terms(lang) : Links.privacy(lang));
        _taps.add(r);
        spans.add(TextSpan(text: isTerms ? t.terms : t.privacy, style: link, recognizer: r));
      }
    }
    return spans;
  }

  void _start() {
    final app = AppScope.read(context);
    app.store.update((p) => p.copyWith(welcomeDone: true));
    app.ads.init();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    for (final r in _taps) {
      r.dispose();
    }
    _taps.clear();
    return Scaffold(
      body: Stack(children: [
        const AppBackground(),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: const EdgeInsets.all(Space.lg),
                child: Column(children: [
                  const Spacer(),
                  const Logo(size: 46),
                  const SizedBox(height: Space.xl),
                  ShipView(ship: ships.first, size: 150),
                  const SizedBox(height: Space.xl),
                  Text(t.welcomeTitle, style: AppType.title, textAlign: TextAlign.center),
                  const SizedBox(height: Space.sm),
                  Text(t.welcomeSubtitle,
                      style: AppType.body.copyWith(color: Palette.textMuted), textAlign: TextAlign.center),
                  const SizedBox(height: Space.lg),
                  Panel(
                    padding: const EdgeInsets.all(Space.md),
                    child: Row(children: [
                      const Icon(Icons.wifi_off_rounded, color: Palette.mint, size: 20),
                      const SizedBox(width: Space.sm),
                      Expanded(child: Text(t.welcomeOffline, style: AppType.caption.copyWith(color: Palette.textMuted))),
                    ]),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: AppButton(label: t.welcomeStart, icon: Icons.rocket_launch_rounded, onTap: _start),
                  ),
                  const SizedBox(height: Space.md),
                  Text.rich(
                    TextSpan(style: AppType.caption.copyWith(color: Palette.textDim), children: _legal(context)),
                    textAlign: TextAlign.center,
                  ),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

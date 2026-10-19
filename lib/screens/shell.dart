import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../theme/palette.dart';
import '../theme/tokens.dart';
import '../ui/widgets.dart';
import 'hangar_screen.dart';
import 'home_screen.dart';
import 'settings_screen.dart';

/// Abas do rodapé: Jogar, Hangar e Ajustes (mesmo estilo de barra dos outros jogos).
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final profile = context.profile;
    final giftDot = profile.giftAvailable(AppScope.of(context).store.today);
    final tabs = [
      (Icons.sports_esports_rounded, t.tabPlay, giftDot),
      (Icons.rocket_launch_rounded, t.tabHangar, false),
      (Icons.settings_rounded, t.tabSettings, false),
    ];
    return Scaffold(
      body: Stack(children: [
        const AppBackground(),
        IndexedStack(index: _tab, children: [
          HomeScreen(onOpenHangar: () => setState(() => _tab = 1)),
          const HangarScreen(),
          const SettingsScreen(),
        ]),
      ]),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xF2080B18),
          border: Border(top: BorderSide(color: Palette.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 72,
            child: Row(children: [
              for (var i = 0; i < tabs.length; i++)
                Expanded(
                  child: Pressable(
                    onTap: () => setState(() => _tab = i),
                    semanticLabel: tabs[i].$2,
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      AnimatedContainer(
                        duration: Durations2.fast,
                        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.xs),
                        decoration: BoxDecoration(
                          color: i == _tab ? Palette.primary.fade(0.14) : Colors.transparent,
                          borderRadius: BorderRadius.circular(Radii.pill),
                        ),
                        child: Stack(clipBehavior: Clip.none, children: [
                          Icon(tabs[i].$1, color: i == _tab ? Palette.primary : Palette.textDim, size: 26),
                          if (tabs[i].$3)
                            Positioned(
                              right: -4,
                              top: -2,
                              child: Container(
                                width: 9,
                                height: 9,
                                decoration: const BoxDecoration(color: Palette.coin, shape: BoxShape.circle),
                              ),
                            ),
                        ]),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tabs[i].$2,
                        style: AppType.caption.copyWith(
                          fontWeight: i == _tab ? FontWeight.w700 : FontWeight.w400,
                          color: i == _tab ? Palette.primary : Palette.textDim,
                        ),
                      ),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

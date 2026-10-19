import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../game/levels.dart';
import '../game/world.dart';
import '../theme/palette.dart';
import '../theme/tokens.dart';
import '../ui/widgets.dart';
import 'game_screen.dart';

const _sectorColors = [Palette.cyan, Palette.pink, Palette.violet, Palette.mint, Palette.coin, Palette.danger];

/// Mapa da campanha: 6 setores com 10 fases cada.
class LevelsScreen extends StatelessWidget {
  const LevelsScreen({super.key});

  static Route<void> route() => MaterialPageRoute(builder: (_) => const LevelsScreen());

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final p = context.profile;
    return Scaffold(
      body: Stack(children: [
        const AppBackground(),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(Space.xs, Space.xs, Space.lg, 0),
                  child: Row(children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded, color: Palette.text),
                      tooltip: t.back,
                    ),
                    Expanded(child: Text(t.campaign, style: AppType.title)),
                    StarRow(stars: 1, max: 1, size: 18),
                    const SizedBox(width: Space.xs),
                    Text('${p.totalStars}/${levelCount * 3}', style: AppType.bodyStrong.copyWith(color: Palette.coin)),
                  ]),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xl),
                    itemCount: sectorCount,
                    itemBuilder: (context, s) => _Sector(sector: s),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Sector extends StatelessWidget {
  const _Sector({required this.sector});
  final int sector;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final p = context.profile;
    final color = _sectorColors[sector % _sectorColors.length];
    final first = sector * levelsPerSector + 1;
    final locked = first > p.unlocked;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.lg),
      child: Panel(
        padding: const EdgeInsets.all(Space.md),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: color.fade(0.6), blurRadius: 8)],
              ),
            ),
            const SizedBox(width: Space.sm),
            SectionLabel(t.sectorLabel(sector + 1), color: color),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Text(t.sectorNames[sector],
                  style: AppType.bodyStrong.copyWith(color: locked ? Palette.textDim : Palette.text),
                  overflow: TextOverflow.ellipsis),
            ),
          ]),
          const SizedBox(height: Space.md),
          GridView.count(
            crossAxisCount: 5,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: Space.sm,
            crossAxisSpacing: Space.sm,
            childAspectRatio: 0.82,
            children: [
              for (var l = first; l < first + levelsPerSector; l++) _LevelTile(level: l, color: color),
            ],
          ),
        ]),
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({required this.level, required this.color});
  final int level;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final p = context.profile;
    final locked = level > p.unlocked;
    final stars = p.stars[level] ?? 0;
    final boss = isBossLevel(level);
    final current = !locked && stars == 0;
    return Pressable(
      onTap: locked ? null : () => Navigator.of(context).push(GameScreen.route(mode: GameMode.campaign, level: level)),
      semanticLabel: '${t.level(level)}${boss ? ' · ${t.boss}' : ''}${locked ? ' · ${t.locked}' : ''}',
      child: Container(
        decoration: BoxDecoration(
          color: current ? color.fade(0.16) : Palette.surfaceAlt.fade(locked ? 0.5 : 1),
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(color: current ? color : (boss && !locked ? color.fade(0.5) : Palette.border)),
          boxShadow: current ? [BoxShadow(color: color.fade(0.35), blurRadius: 12)] : null,
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (locked)
            const Icon(Icons.lock_rounded, size: 18, color: Palette.textDim)
          else if (boss)
            Icon(Icons.dangerous_rounded, size: 18, color: color)
          else
            const SizedBox(height: 4),
          Text('$level',
              style: AppType.heading.copyWith(
                  fontSize: boss ? 15 : 18, color: locked ? Palette.textDim : Palette.text, height: 1.2)),
          const SizedBox(height: 2),
          if (!locked) StarRow(stars: stars, size: 11),
        ]),
      ),
    );
  }
}

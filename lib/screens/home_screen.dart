import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../game/economy.dart';
import '../game/levels.dart';
import '../game/ships.dart';
import '../game/world.dart';
import '../theme/palette.dart';
import '../theme/tokens.dart';
import '../ui/art_views.dart';
import '../ui/widgets.dart';
import 'game_screen.dart';
import 'levels_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenHangar});
  final VoidCallback onOpenHangar;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  GameMode _mode = GameMode.campaign;

  int _nextLevel(BuildContext context) {
    final p = context.profile;
    // Próxima fase ainda sem estrelas; se tudo vencido, a última.
    for (var l = 1; l <= p.unlocked; l++) {
      if (!p.stars.containsKey(l)) return l;
    }
    return p.unlocked;
  }

  void _play(BuildContext context) {
    final level = _nextLevel(context);
    Navigator.of(context).push(GameScreen.route(mode: _mode, level: level));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final p = context.profile;
    final store = AppScope.of(context).store;
    final ship = shipById(p.equipped);
    final level = _nextLevel(context);
    final gift = p.giftAvailable(store.today);
    // Celulares 16:9 mais baixos: logo, nave e cartões menores para tudo caber sem rolar.
    final compact = MediaQuery.sizeOf(context).height < 760;

    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 0),
              child: Align(alignment: Alignment.centerRight, child: CoinBadge()),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
                children: [
                  Center(child: Logo(size: compact ? 34 : 44)),
                  const SizedBox(height: Space.md),
                  Pressable(
                    onTap: widget.onOpenHangar,
                    semanticLabel: t.shipNames[ship.id],
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: Space.md),
                      decoration: BoxDecoration(
                        color: Palette.surface.fade(0.55),
                        borderRadius: BorderRadius.circular(Radii.xl),
                        border: Border.all(color: Palette.border),
                      ),
                      child: Column(children: [
                        ShipView(ship: ship, size: compact ? 84 : 130),
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Icon(Icons.rocket_launch_outlined, size: 16, color: Palette.textMuted),
                          const SizedBox(width: Space.xs),
                          Text('${t.shipNames[ship.id]} · ${t.shipLevel(p.levelOf(ship.id))}',
                              style: AppType.caption.copyWith(color: Palette.textMuted)),
                        ]),
                      ]),
                    ),
                  ),
                  const SizedBox(height: Space.lg),
                  Row(children: [
                    Expanded(
                      child: _ModeCard(
                        selected: _mode == GameMode.campaign,
                        icon: Icons.public_rounded,
                        title: t.campaign,
                        body: p.campaignDone ? t.campaignDone : t.campaignProgress(sectorOf(level) + 1, level),
                        footer: StarRow(stars: 3, size: 12, max: 1),
                        footerText: t.starsTotal(p.totalStars, levelCount * 3),
                        onTap: () => setState(() => _mode = GameMode.campaign),
                      ),
                    ),
                    const SizedBox(width: Space.md),
                    Expanded(
                      child: _ModeCard(
                        selected: _mode == GameMode.endless,
                        icon: Icons.all_inclusive_rounded,
                        title: t.endless,
                        body: t.endlessDescription,
                        footer: const Icon(Icons.emoji_events_rounded, size: 13, color: Palette.coin),
                        footerText: '${t.best}: ${t.number(p.bestEndless)}',
                        onTap: () => setState(() => _mode = GameMode.endless),
                      ),
                    ),
                  ]),
                  const SizedBox(height: Space.md),
                  if (gift) ...[
                    Pressable(
                      onTap: () => showGiftSheet(context),
                      semanticLabel: t.giftReady,
                      child: Panel(
                        highlight: Palette.coin,
                        child: Row(children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(color: Palette.coin.fade(0.14), shape: BoxShape.circle),
                            child: const Icon(Icons.card_giftcard_rounded, color: Palette.coin),
                          ),
                          const SizedBox(width: Space.md),
                          Expanded(child: Text(t.giftReady, style: AppType.bodyStrong.copyWith(color: Palette.coin))),
                          const Icon(Icons.chevron_right_rounded, color: Palette.coin),
                        ]),
                      ),
                    ),
                    const SizedBox(height: Space.md),
                  ],
                  Pressable(
                    onTap: () => Navigator.of(context).push(LevelsScreen.route()),
                    semanticLabel: t.chooseLevel,
                    child: Panel(
                      child: Row(children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(color: Palette.primary.fade(0.14), shape: BoxShape.circle),
                          child: const Icon(Icons.map_rounded, color: Palette.primary),
                        ),
                        const SizedBox(width: Space.md),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(t.chooseLevel, style: AppType.bodyStrong),
                            Text(
                              '${t.sectorLabel(sectorOf(level) + 1)} · ${t.sectorNames[sectorOf(level)]}',
                              style: AppType.caption.copyWith(color: Palette.textMuted),
                            ),
                          ]),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: Palette.textMuted),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
              child: Column(children: [
                SizedBox(
                  width: double.infinity,
                  child: AppButton(
                    label: _mode == GameMode.campaign ? '${t.play} · ${t.level(level)}' : '${t.play} · ${t.endless}',
                    icon: Icons.play_arrow_rounded,
                    onTap: () => _play(context),
                  ),
                ),
                const SizedBox(height: Space.sm),
                Text(t.hint, style: AppType.caption.copyWith(color: Palette.textDim), textAlign: TextAlign.center),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.body,
    required this.footer,
    required this.footerText,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String title;
  final String body;
  final Widget footer;
  final String footerText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        semanticLabel: '$title. $body',
        child: AnimatedContainer(
          duration: Durations2.fast,
          height: MediaQuery.sizeOf(context).height < 760 ? 150 : 176,
          padding: const EdgeInsets.all(Space.md),
          decoration: BoxDecoration(
            color: selected ? Palette.primary.fade(0.1) : Palette.surface.fade(0.92),
            borderRadius: BorderRadius.circular(Radii.lg),
            border: Border.all(color: selected ? Palette.primary : Palette.border, width: selected ? 1.4 : 1),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: selected ? Palette.primary : Palette.primary.fade(0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20, color: selected ? Palette.onPrimary : Palette.primary),
            ),
            const SizedBox(height: Space.sm),
            Text(title, style: AppType.heading, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: Space.xxs),
            Expanded(
              child: Text(body,
                  style: AppType.caption.copyWith(color: Palette.textMuted), maxLines: 3, overflow: TextOverflow.ellipsis),
            ),
            Row(children: [
              footer,
              const SizedBox(width: Space.xs),
              Expanded(
                child: Text(footerText,
                    style: AppType.caption.copyWith(color: Palette.coin, fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
            ]),
          ]),
        ),
      );
}

/// Presente diário: abrir normal ou em dobro com vídeo.
Future<void> showGiftSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => const _GiftSheet(),
  );
}

class _GiftSheet extends StatefulWidget {
  const _GiftSheet();

  @override
  State<_GiftSheet> createState() => _GiftSheetState();
}

class _GiftSheetState extends State<_GiftSheet> {
  bool _busy = false;

  Future<void> _open({required bool doubled}) async {
    final app = AppScope.read(context);
    final t = context.t;
    final messenger = ScaffoldMessenger.of(context);
    if (doubled) {
      setState(() => _busy = true);
      final ok = await app.ads.showRewarded();
      if (!mounted) return;
      setState(() => _busy = false);
      if (!ok) {
        showToast(context, t.adFailed, color: Palette.danger, icon: Icons.error_outline_rounded);
        return;
      }
    }
    final result = app.store.profile.openGift(app.store.today, doubled: doubled);
    if (result == null) return;
    app.store.set(result.$1);
    app.sfx.play('power');
    if (!mounted) return;
    Navigator.of(context).pop();
    messenger.hideCurrentSnackBar();
    if (context.mounted) showToast(context, t.giftOpened(result.$2), color: Palette.coin, icon: Icons.card_giftcard_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final p = context.profile;
    final today = AppScope.of(context).store.today;
    final streak = p.nextGiftStreak(today);
    final value = dailyGiftValue(streak);
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(Space.md),
        padding: const EdgeInsets.all(Space.xl),
        decoration: BoxDecoration(
          color: Palette.surface,
          borderRadius: BorderRadius.circular(Radii.xl),
          border: Border.all(color: Palette.coin.fade(0.5)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.card_giftcard_rounded, size: 56, color: Palette.coin),
          const SizedBox(height: Space.sm),
          Text(t.giftTitle, style: AppType.title),
          const SizedBox(height: Space.xs),
          Text(t.giftBody(value), style: AppType.body.copyWith(color: Palette.textMuted), textAlign: TextAlign.center),
          const SizedBox(height: Space.md),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var d = 1; d <= dailyGiftValues.length; d++)
              Container(
                width: 34,
                height: 34,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: d <= ((streak - 1) % 7) + 1 ? Palette.coin.fade(0.2) : Palette.surfaceAlt,
                  border: Border.all(color: d == ((streak - 1) % 7) + 1 ? Palette.coin : Palette.border),
                ),
                child: Text('$d', style: AppType.caption.copyWith(fontWeight: FontWeight.w700)),
              ),
          ]),
          const SizedBox(height: Space.xs),
          Text(t.giftStreak(streak), style: AppType.caption.copyWith(color: Palette.textDim)),
          const SizedBox(height: Space.lg),
          SizedBox(
            width: double.infinity,
            child: AppButton(
              label: t.giftDouble,
              icon: Icons.play_circle_fill_rounded,
              variant: ButtonVariant.coin,
              onTap: _busy ? null : () => _open(doubled: true),
            ),
          ),
          const SizedBox(height: Space.sm),
          SizedBox(
            width: double.infinity,
            child: AppButton(
              label: '${t.giftOpen} · +$value',
              variant: ButtonVariant.secondary,
              large: false,
              onTap: _busy ? null : () => _open(doubled: false),
            ),
          ),
        ]),
      ),
    );
  }
}

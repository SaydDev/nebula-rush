import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../game/economy.dart';
import '../game/ships.dart';
import '../theme/palette.dart';
import '../theme/tokens.dart';
import '../ui/art_views.dart';
import '../ui/widgets.dart';

/// Hangar: escolher, comprar e melhorar naves; vídeo opcional de moedas grátis.
class HangarScreen extends StatefulWidget {
  const HangarScreen({super.key});

  @override
  State<HangarScreen> createState() => _HangarScreenState();
}

class _HangarScreenState extends State<HangarScreen> {
  String? _viewing;
  bool _busy = false;

  void _buy(ShipDef ship) {
    final app = AppScope.read(context);
    final t = context.t;
    final next = app.store.profile.buy(ship);
    if (next == null) {
      showToast(context, t.notEnough, color: Palette.danger, icon: Icons.error_outline_rounded);
      return;
    }
    app.store.set(next);
    app.sfx.play('power');
    showToast(context, t.bought(t.shipNames[ship.id]!), color: Palette.mint, icon: Icons.rocket_launch_rounded);
  }

  void _upgrade(ShipDef ship) {
    final app = AppScope.read(context);
    final t = context.t;
    final next = app.store.profile.upgrade(ship);
    if (next == null) {
      showToast(context, t.notEnough, color: Palette.danger, icon: Icons.error_outline_rounded);
      return;
    }
    app.store.set(next);
    app.sfx.play('power');
    showToast(context, t.upgraded(t.shipNames[ship.id]!, next.levelOf(ship.id)),
        color: Palette.primary, icon: Icons.trending_up_rounded);
  }

  Future<void> _freeCoins() async {
    final app = AppScope.read(context);
    final t = context.t;
    setState(() => _busy = true);
    final ok = await app.ads.showRewarded();
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      showToast(context, t.adFailed, color: Palette.danger, icon: Icons.error_outline_rounded);
      return;
    }
    final next = app.store.profile.claimFreeCoins(app.store.today);
    if (next == null) return;
    app.store.set(next);
    app.sfx.play('coin');
    showToast(context, t.giftOpened(freeCoinsAmount), color: Palette.coin, icon: Icons.paid_rounded);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final p = context.profile;
    final store = AppScope.of(context).store;
    final ship = shipById(_viewing ?? p.equipped);
    final owned = p.owned.contains(ship.id);
    final equipped = p.equipped == ship.id;
    final level = p.levelOf(ship.id);
    final cost = upgradeCost(ship, level);
    final rating = ratingOf(ship.weapon);
    final color = Color(ship.primary);
    final freeLeft = p.freeCoinsLeft(store.today);

    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xl),
            children: [
              Row(children: [
                Expanded(child: Text(t.hangarTitle, style: AppType.title)),
                const CoinBadge(),
              ]),
              const SizedBox(height: Space.md),
              Container(
                padding: const EdgeInsets.all(Space.lg),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(Radii.xl),
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.4),
                    radius: 1.1,
                    colors: [color.fade(0.22), Palette.surface.fade(0.92)],
                  ),
                  border: Border.all(color: color.fade(0.45)),
                ),
                child: Column(children: [
                  ShipView(ship: ship, size: 150, dim: !owned),
                  Text(t.shipNames[ship.id]!, style: AppType.title.copyWith(color: color)),
                  const SizedBox(height: Space.xxs),
                  Text(t.weaponNames[ship.weapon.name]!, style: AppType.label.copyWith(color: Palette.textMuted)),
                  const SizedBox(height: Space.sm),
                  Text(t.shipDescriptions[ship.id]!,
                      textAlign: TextAlign.center, style: AppType.body.copyWith(color: Palette.textMuted)),
                  const SizedBox(height: Space.lg),
                  RatingBar(label: t.statPower, value: rating.power, color: color),
                  const SizedBox(height: Space.sm),
                  RatingBar(label: t.statRate, value: rating.rate, color: color),
                  const SizedBox(height: Space.sm),
                  RatingBar(label: t.statCoverage, value: rating.coverage, color: color),
                  const SizedBox(height: Space.lg),
                  if (owned) ...[
                    Row(children: [
                      Text(level >= maxShipLevel ? t.maxLevel : t.shipLevel(level), style: AppType.heading),
                      const Spacer(),
                      Text(t.damageBonus(((damageMultiplier(level) - 1) * 100).round()),
                          style: AppType.bodyStrong.copyWith(color: Palette.mint)),
                    ]),
                    const SizedBox(height: Space.sm),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: level / maxShipLevel,
                        minHeight: 8,
                        backgroundColor: Palette.surfaceAlt,
                        valueColor: AlwaysStoppedAnimation(color),
                      ),
                    ),
                    const SizedBox(height: Space.lg),
                    Row(children: [
                      Expanded(
                        flex: 2,
                        child: AppButton(
                          label: equipped ? t.equipped : t.equip,
                          icon: equipped ? Icons.check_rounded : null,
                          variant: ButtonVariant.secondary,
                          large: false,
                          onTap: equipped
                              ? null
                              : () => AppScope.read(context).store.set(p.equip(ship) ?? p),
                        ),
                      ),
                      const SizedBox(width: Space.sm),
                      Expanded(
                        flex: 3,
                        child: AppButton(
                          label: cost == null ? t.maxLevel : t.upgrade,
                          variant: ButtonVariant.coin,
                          large: false,
                          trailing: cost == null
                              ? null
                              : Row(mainAxisSize: MainAxisSize.min, children: [
                                  const CoinDot(size: 14),
                                  const SizedBox(width: 4),
                                  Text(t.number(cost),
                                      style: AppType.bodyStrong.copyWith(color: const Color(0xFF2A1A00))),
                                ]),
                          onTap: cost == null ? null : () => _upgrade(ship),
                        ),
                      ),
                    ]),
                  ] else
                    SizedBox(
                      width: double.infinity,
                      child: AppButton(
                        label: t.buy,
                        variant: ButtonVariant.coin,
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          const CoinDot(size: 16),
                          const SizedBox(width: 4),
                          Text(t.number(ship.price), style: AppType.heading.copyWith(color: const Color(0xFF2A1A00))),
                        ]),
                        onTap: () => _buy(ship),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: Space.md),
              SizedBox(
                height: 104,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: ships.length,
                  separatorBuilder: (_, _) => const SizedBox(width: Space.sm),
                  itemBuilder: (context, i) {
                    final s = ships[i];
                    final selected = s.id == ship.id;
                    final has = p.owned.contains(s.id);
                    return Pressable(
                      onTap: () => setState(() => _viewing = s.id),
                      semanticLabel: t.shipNames[s.id],
                      child: AnimatedContainer(
                        duration: Durations2.fast,
                        width: 86,
                        decoration: BoxDecoration(
                          color: selected ? Color(s.primary).fade(0.14) : Palette.surface.fade(0.9),
                          borderRadius: BorderRadius.circular(Radii.md),
                          border: Border.all(
                              color: selected ? Color(s.primary) : Palette.border, width: selected ? 1.4 : 1),
                        ),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          ShipView(ship: s, size: 56, animate: false, dim: !has),
                          const SizedBox(height: 2),
                          if (has)
                            Text(t.shipNames[s.id]!,
                                style: AppType.caption.copyWith(
                                    color: p.equipped == s.id ? Color(s.primary) : Palette.textMuted,
                                    fontWeight: FontWeight.w600),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis)
                          else
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              const CoinDot(size: 11),
                              const SizedBox(width: 3),
                              Text(t.number(s.price), style: AppType.caption.copyWith(color: Palette.coin)),
                            ]),
                        ]),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: Space.md),
              Panel(
                child: Row(children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: Palette.coin.fade(0.14), shape: BoxShape.circle),
                    child: const Icon(Icons.smart_display_rounded, color: Palette.coin),
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t.freeCoins, style: AppType.bodyStrong),
                      Text(freeLeft > 0 ? t.freeCoinsBody(freeCoinsAmount, freeLeft) : t.freeCoinsDone,
                          style: AppType.caption.copyWith(color: Palette.textMuted)),
                    ]),
                  ),
                  const SizedBox(width: Space.sm),
                  AppButton(
                    label: t.freeCoinsWatch,
                    variant: ButtonVariant.coin,
                    large: false,
                    onTap: freeLeft > 0 && !_busy ? _freeCoins : null,
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

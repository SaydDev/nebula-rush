import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../game/ad_policy.dart';
import '../game/economy.dart';
import '../game/levels.dart';
import '../game/ships.dart';
import '../game/weapons.dart';
import '../game/world.dart';
import '../i18n/languages.dart';
import '../i18n/strings.dart';
import '../render/game_painter.dart';
import '../render/sprites.dart';
import '../theme/palette.dart';
import '../theme/tokens.dart';
import '../ui/widgets.dart';

/// Contadores da sessão para a política de intersticiais (zeram quando o app fecha).
abstract final class _AdSession {
  static int runs = 0;
  static int runsSinceLast = 0;
  static DateTime? lastShown;
}

enum _Overlay { none, pause, defeat, results }

class _Result {
  _Result({
    required this.victory,
    required this.score,
    required this.kills,
    required this.collected,
    required this.reward,
    required this.stars,
    required this.newBest,
    required this.wave,
  });

  final bool victory;
  final int score;
  final int kills;
  final int collected;
  final int reward;
  final int stars;
  final bool newBest;
  final int wave;
  bool doubled = false;
  bool watchedAd = false;

  int get total => collected + reward;
}

typedef _Hud = ({
  int lives,
  int power,
  int score,
  int coins,
  int nova,
  int bossHp,
  String? boss,
  int wave,
  int waves,
});

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.mode, required this.level});

  final GameMode mode;
  final int level;

  static Route<void> route({required GameMode mode, required int level}) => PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => GameScreen(mode: mode, level: level),
        transitionDuration: const Duration(milliseconds: 280),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
      );

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  final _repaint = _Repaint();
  final _stars = Starfield();
  final _hud = ValueNotifier<_Hud?>(null);
  final _banner = ValueNotifier<(String, Color, int)?>(null);
  final _toast = ValueNotifier<(String, Color, int)?>(null);
  final _tutorial = ValueNotifier<bool>(false);

  GameWorld? _world;
  SpriteAtlas? _atlas;
  Size? _gameSize;
  Duration _last = Duration.zero;
  _Overlay _overlay = _Overlay.none;
  _Result? _result;
  int _revivesUsed = 0;
  int _bannerSeen = 0;
  double _victoryDelay = -1;
  int? _pointer;
  double _tutorialMoved = 0;
  bool _busyAd = false;
  bool _god = false;
  static const _demo = bool.fromEnvironment('NEBULA_DEMO');
  int _toastSerial = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_tick)..start();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _repaint.dispose();
    _hud.dispose();
    _banner.dispose();
    _toast.dispose();
    _tutorial.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _overlay == _Overlay.none && _world != null) {
      setState(() => _overlay = _Overlay.pause);
    }
  }

  /// Textos sem assinar mudanças (para callbacks fora do build).
  Strings get _t => stringsFor(AppScope.read(context).store.profile.language);

  // ------------------------------------------------------------ preparação

  void _ensureWorld(Size size, double devicePixelRatio) {
    if (_gameSize == size && _world != null) return;
    _gameSize = size;
    final scale = size.width / worldWidth;
    final profile = AppScope.read(context).store.profile;
    final ship = shipById(profile.equipped);
    _world = GameWorld(GameConfig(
      mode: widget.mode,
      level: widget.level,
      ship: ship,
      shipLevel: profile.levelOf(ship.id),
      worldHeight: size.height / scale,
    ));
    // Atalhos só da build de demonstração na web (capturas): ?boss=1 pula para o chefe, ?god=1 não morre.
    if (_demo && kIsWeb) {
      final q = Uri.base.queryParameters;
      if (q['boss'] == '1') _world!.debugSkipToBoss();
      _god = q['god'] == '1';
    }
    _tutorial.value = widget.mode == GameMode.campaign && widget.level == 1 && profile.stats.runs < 2;
    if (_tutorial.value) {
      Future<void>.delayed(const Duration(seconds: 7), () {
        if (mounted) _tutorial.value = false;
      });
    }
    AppScope.read(context).atlasLoader(scale * devicePixelRatio).then((atlas) {
      if (mounted) setState(() => _atlas = atlas);
    });
  }

  // ------------------------------------------------------------ laço

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    final w = _world;
    if (w == null || _atlas == null) return;
    if (_god) w.player.invulnerable = 60;
    if (_overlay == _Overlay.none) w.update(dt);
    if (w.events.isNotEmpty) {
      final app = AppScope.read(context);
      app.sfx.handle(w.events);
      _pickupToasts(w);
      w.events.clear();
    }
    if (w.bannerSerial != _bannerSeen) {
      _bannerSeen = w.bannerSerial;
      _showBanner(w);
    }
    if (_overlay == _Overlay.none) {
      if (w.phase == GamePhase.victory) {
        if (_victoryDelay < 0) _victoryDelay = 2.2;
        _victoryDelay -= dt;
        if (_victoryDelay <= 0) _finish(victory: true);
      } else if (w.phase == GamePhase.defeat) {
        if (canOfferRevive(seconds: w.elapsed, revivesUsed: _revivesUsed)) {
          setState(() => _overlay = _Overlay.defeat);
        } else {
          _finish(victory: false);
        }
      }
      _repaint.ping();
    }
    _publishHud(w);
  }

  void _publishHud(GameWorld w) {
    final b = w.boss;
    final hud = (
      lives: w.player.lives,
      power: w.player.power,
      score: w.score,
      coins: w.coins,
      nova: (w.nova * 40).floor(),
      bossHp: b == null ? -1 : (b.hp / b.maxHp * 200).ceil(),
      boss: b?.def.kind.name,
      wave: w.waveIndex,
      waves: w.totalWaves,
    );
    if (_hud.value != hud) _hud.value = hud;
  }

  void _showBanner(GameWorld w) {
    final t = _t;
    final kind = w.banner;
    if (kind == null) return;
    final (text, color) = switch (kind) {
      BannerKind.wave => (t.wave(w.bannerValue, w.totalWaves), Palette.primary),
      BannerKind.endless => (t.endlessWave(w.bannerValue), Palette.primary),
      BannerKind.boss => (t.bossIncoming, Palette.danger),
      BannerKind.clear => (t.stageClear, Palette.mint),
    };
    _banner.value = (text, color, w.bannerSerial);
  }

  void _pickupToasts(GameWorld w) {
    final t = _t;
    for (final e in w.events) {
      final msg = switch (e) {
        GameEvent.power => (w.player.power >= maxPower ? t.pickupMaxPower : t.pickupPower, Palette.pink),
        GameEvent.shield => (t.pickupShield, Palette.cyan),
        GameEvent.drones => (t.pickupDrones, Palette.violet),
        _ => null,
      };
      if (msg != null) _toast.value = (msg.$1, msg.$2, ++_toastSerial);
    }
  }

  // ------------------------------------------------------------ entrada

  void _onPointerDown(PointerDownEvent e) {
    _pointer ??= e.pointer;
  }

  void _onPointerMove(PointerMoveEvent e) {
    final w = _world, size = _gameSize;
    if (w == null || size == null || e.pointer != _pointer || _overlay != _Overlay.none) return;
    final scale = size.width / worldWidth;
    final sens = AppScope.read(context).store.profile.settings.sensitivity;
    w.movePlayer(e.delta.dx / scale * sens, e.delta.dy / scale * sens);
    if (_tutorial.value) {
      _tutorialMoved += e.delta.distance;
      if (_tutorialMoved > 120) _tutorial.value = false;
    }
  }

  void _onPointerUp(PointerEvent e) {
    if (e.pointer == _pointer) _pointer = null;
  }

  // ------------------------------------------------------------ fim de partida

  void _finish({required bool victory}) {
    final w = _world!;
    final app = AppScope.read(context);
    final store = app.store;
    final before = store.profile;
    final seconds = w.elapsed.round();
    _Result result;
    if (victory && widget.mode == GameMode.campaign) {
      final (next, reward) = before.winLevel(
        level: widget.level,
        stars: w.stars,
        collected: w.coins,
        kills: w.kills,
        seconds: seconds,
      );
      store.set(next);
      result = _Result(
        victory: true,
        score: w.score,
        kills: w.kills,
        collected: w.coins,
        reward: reward,
        stars: w.stars,
        newBest: false,
        wave: w.waveIndex,
      );
    } else {
      final endless = widget.mode == GameMode.endless;
      store.set(before.endRun(
        collected: w.coins,
        kills: w.kills,
        seconds: seconds,
        endlessScore: endless ? w.score : null,
      ));
      result = _Result(
        victory: false,
        score: w.score,
        kills: w.kills,
        collected: w.coins,
        reward: endless ? endlessReward(w.score) : 0,
        stars: 0,
        newBest: endless && w.score > before.bestEndless && w.score > 0,
        wave: w.waveIndex + 1,
      );
    }
    store.flush();
    _AdSession.runs++;
    _AdSession.runsSinceLast++;
    setState(() {
      _result = result;
      _overlay = _Overlay.results;
    });
  }

  Future<void> _revive() async {
    final app = AppScope.read(context);
    final t = _t;
    setState(() => _busyAd = true);
    final ok = await app.ads.showRewarded();
    if (!mounted) return;
    setState(() => _busyAd = false);
    if (!ok) {
      showToast(context, t.adFailed, color: Palette.danger, icon: Icons.error_outline_rounded);
      return;
    }
    _revivesUsed++;
    _world!.revive();
    setState(() => _overlay = _Overlay.none);
  }

  Future<void> _doubleCoins() async {
    final r = _result;
    if (r == null || r.doubled) return;
    final app = AppScope.read(context);
    final t = _t;
    setState(() => _busyAd = true);
    final ok = await app.ads.showRewarded();
    if (!mounted) return;
    setState(() => _busyAd = false);
    if (!ok) {
      showToast(context, t.adFailed, color: Palette.danger, icon: Icons.error_outline_rounded);
      return;
    }
    app.store.update((p) => p.addCoins(r.total));
    app.sfx.play('coin', minGapMs: 0);
    setState(() {
      r.doubled = true;
      r.watchedAd = true;
    });
    showToast(context, t.doubled(r.total), color: Palette.coin, icon: Icons.paid_rounded);
  }

  /// Sai da tela de resultado (talvez com um intersticial antes) e vai para [next].
  Future<void> _leave(VoidCallback next) async {
    final app = AppScope.read(context);
    final last = _AdSession.lastShown;
    final show = shouldShowInterstitial(
      runsThisSession: _AdSession.runs,
      runsSinceLast: _AdSession.runsSinceLast,
      secondsSinceLast: last == null ? double.infinity : DateTime.now().difference(last).inSeconds.toDouble(),
      watchedRewarded: _result?.watchedAd ?? false,
    );
    if (show) {
      _AdSession.lastShown = DateTime.now();
      _AdSession.runsSinceLast = 0;
      await app.ads.showInterstitial();
    }
    if (mounted) next();
  }

  void _restart() => Navigator.of(context).pushReplacement(GameScreen.route(mode: widget.mode, level: widget.level));

  void _quitMidGame() {
    final w = _world;
    if (w != null && _overlay != _Overlay.results) {
      final store = AppScope.read(context).store;
      store.set(store.profile.endRun(collected: w.coins, kills: w.kills, seconds: w.elapsed.round()));
    }
    Navigator.of(context).pop();
  }

  // ------------------------------------------------------------ tela

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_overlay == _Overlay.none) {
          setState(() => _overlay = _Overlay.pause);
        } else if (_overlay == _Overlay.pause) {
          setState(() => _overlay = _Overlay.none);
        }
      },
      child: Scaffold(
        backgroundColor: Palette.bg,
        body: Stack(children: [
          const AppBackground(),
          LayoutBuilder(builder: (context, constraints) {
            // Em telas largas (tablets), a área de jogo fica centralizada numa proporção de celular.
            final h = constraints.maxHeight;
            final w = math.min(constraints.maxWidth, h / 1.5);
            final size = Size(w, h);
            _ensureWorld(size, mq.devicePixelRatio);
            return Center(
              child: SizedBox(
                width: w,
                height: h,
                child: ClipRect(child: _buildGame(context, size)),
              ),
            );
          }),
        ]),
      ),
    );
  }

  Widget _buildGame(BuildContext context, Size size) {
    final world = _world!;
    final atlas = _atlas;
    final settings = context.profile.settings;
    final sector = widget.mode == GameMode.campaign ? sectorOf(widget.level) : (world.waveIndex ~/ 6);
    return Stack(children: [
      Positioned.fill(
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _onPointerDown,
          onPointerMove: _onPointerMove,
          onPointerUp: _onPointerUp,
          onPointerCancel: _onPointerUp,
          child: atlas == null
              ? const Center(child: CircularProgressIndicator(color: Palette.primary))
              : RepaintBoundary(
                  child: CustomPaint(
                    size: size,
                    isComplex: true,
                    willChange: true,
                    painter: GamePainter(
                      world: world,
                      atlas: atlas,
                      stars: _stars,
                      sector: sector,
                      shakeEnabled: settings.shake,
                      repaint: _repaint,
                    ),
                  ),
                ),
        ),
      ),
      if (atlas != null) ...[
        _HudLayer(
          hud: _hud,
          banner: _banner,
          toast: _toast,
          tutorial: _tutorial,
          world: world,
          campaign: widget.mode == GameMode.campaign,
          onPause: () => setState(() => _overlay = _Overlay.pause),
          onNova: world.triggerNova,
        ),
        if (_overlay == _Overlay.pause) _pauseOverlay(context),
        if (_overlay == _Overlay.defeat) _defeatOverlay(context),
        if (_overlay == _Overlay.results && _result != null) _resultsOverlay(context, _result!),
      ],
    ]);
  }

  Widget _scrim({required Widget child}) => Positioned.fill(
        child: ColoredBox(
          color: const Color(0xCC05070F),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Space.lg),
                child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: child),
              ),
            ),
          ),
        ),
      );

  Widget _pauseOverlay(BuildContext context) {
    final t = context.t;
    return _scrim(
      child: Panel(
        padding: const EdgeInsets.all(Space.xl),
        radius: Radii.xl,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.pause_circle_filled_rounded, size: 56, color: Palette.primary),
          const SizedBox(height: Space.sm),
          Text(t.paused, style: AppType.title),
          const SizedBox(height: Space.xl),
          SizedBox(
            width: double.infinity,
            child: AppButton(
                label: t.resume,
                icon: Icons.play_arrow_rounded,
                onTap: () => setState(() => _overlay = _Overlay.none)),
          ),
          const SizedBox(height: Space.sm),
          SizedBox(
            width: double.infinity,
            child: AppButton(
                label: t.restart, icon: Icons.replay_rounded, variant: ButtonVariant.secondary, large: false, onTap: _restart),
          ),
          const SizedBox(height: Space.sm),
          SizedBox(
            width: double.infinity,
            child: AppButton(
                label: t.quit, icon: Icons.logout_rounded, variant: ButtonVariant.ghost, large: false, onTap: _quitMidGame),
          ),
        ]),
      ),
    );
  }

  Widget _defeatOverlay(BuildContext context) {
    final t = context.t;
    final simulated = AppScope.of(context).ads.simulated;
    return _scrim(
      child: Panel(
        padding: const EdgeInsets.all(Space.xl),
        radius: Radii.xl,
        highlight: Palette.danger,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.local_fire_department_rounded, size: 56, color: Palette.danger),
          const SizedBox(height: Space.sm),
          Text(t.destroyed, style: AppType.title, textAlign: TextAlign.center),
          const SizedBox(height: Space.sm),
          Text(t.continueBody, style: AppType.body.copyWith(color: Palette.textMuted), textAlign: TextAlign.center),
          const SizedBox(height: Space.xl),
          SizedBox(
            width: double.infinity,
            child: AppButton(
              label: _busyAd ? t.adLoading : t.continueAd,
              icon: Icons.play_circle_fill_rounded,
              onTap: _busyAd ? null : _revive,
            ),
          ),
          if (simulated) ...[
            const SizedBox(height: Space.xs),
            Text(t.adSimulated, style: AppType.caption.copyWith(color: Palette.textDim)),
          ],
          const SizedBox(height: Space.sm),
          SizedBox(
            width: double.infinity,
            child: AppButton(
              label: t.giveUp,
              variant: ButtonVariant.ghost,
              large: false,
              onTap: _busyAd ? null : () => _finish(victory: false),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _resultsOverlay(BuildContext context, _Result r) {
    final t = context.t;
    final endless = widget.mode == GameMode.endless;
    final campaignEnd = r.victory && widget.level >= levelCount;
    final color = r.victory ? Palette.mint : Palette.danger;
    Widget row(String label, String value, {Color? valueColor}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.xs),
          child: Row(children: [
            Expanded(child: Text(label, style: AppType.body.copyWith(color: Palette.textMuted))),
            Text(value, style: AppType.bodyStrong.copyWith(color: valueColor ?? Palette.text)),
          ]),
        );
    return _scrim(
      child: Panel(
        padding: const EdgeInsets.all(Space.xl),
        radius: Radii.xl,
        highlight: color,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (r.victory) ...[
            _StarsReveal(stars: r.stars),
            const SizedBox(height: Space.sm),
          ] else
            Icon(endless ? Icons.all_inclusive_rounded : Icons.flag_rounded, size: 48, color: color),
          Text(r.victory ? t.victory : t.gameOver, style: AppType.title.copyWith(color: color)),
          if (!endless)
            Text(t.level(widget.level), style: AppType.label.copyWith(color: Palette.textDim)),
          if (r.newBest) ...[
            const SizedBox(height: Space.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.xs),
              decoration: BoxDecoration(
                  color: Palette.coin.fade(0.15), borderRadius: BorderRadius.circular(Radii.pill)),
              child: Text(t.newBest, style: AppType.bodyStrong.copyWith(color: Palette.coin)),
            ),
          ],
          const SizedBox(height: Space.lg),
          row(t.score, t.number(r.score)),
          row(t.kills, t.number(r.kills)),
          if (endless) row(t.wavesReached, '${r.wave}'),
          row(t.coinsCollected, '+${t.number(r.collected)}', valueColor: Palette.coin),
          if (r.reward > 0) row(r.victory ? t.levelReward : t.scoreBonus, '+${t.number(r.reward)}', valueColor: Palette.coin),
          const Divider(color: Palette.border, height: Space.xl),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const CoinDot(size: 24),
            const SizedBox(width: Space.sm),
            Text(t.coinsTotal(r.doubled ? r.total * 2 : r.total),
                style: AppType.number.copyWith(color: Palette.coin)),
          ]),
          if (campaignEnd) ...[
            const SizedBox(height: Space.sm),
            Text(t.campaignFinished, style: AppType.body.copyWith(color: Palette.mint), textAlign: TextAlign.center),
          ],
          const SizedBox(height: Space.lg),
          if (r.total > 0 && !r.doubled) ...[
            SizedBox(
              width: double.infinity,
              child: AppButton(
                label: _busyAd ? t.adLoading : t.doubleCoins,
                icon: Icons.play_circle_fill_rounded,
                variant: ButtonVariant.coin,
                large: false,
                onTap: _busyAd ? null : _doubleCoins,
              ),
            ),
            const SizedBox(height: Space.sm),
          ],
          if (r.victory && !endless && widget.level < levelCount)
            SizedBox(
              width: double.infinity,
              child: AppButton(
                label: t.nextLevel,
                icon: Icons.arrow_forward_rounded,
                onTap: _busyAd
                    ? null
                    : () => _leave(() => Navigator.of(context)
                        .pushReplacement(GameScreen.route(mode: widget.mode, level: widget.level + 1))),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: AppButton(
                label: t.retry,
                icon: Icons.replay_rounded,
                onTap: _busyAd ? null : () => _leave(_restart),
              ),
            ),
          const SizedBox(height: Space.sm),
          Row(children: [
            if (r.victory && !endless) ...[
              Expanded(
                child: AppButton(
                  label: t.retry,
                  variant: ButtonVariant.secondary,
                  large: false,
                  onTap: _busyAd ? null : () => _leave(_restart),
                ),
              ),
              const SizedBox(width: Space.sm),
            ],
            Expanded(
              child: AppButton(
                label: t.menu,
                variant: ButtonVariant.secondary,
                large: false,
                onTap: _busyAd ? null : () => _leave(() => Navigator.of(context).pop()),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _Repaint extends ChangeNotifier {
  void ping() => notifyListeners();
}

/// Estrelas da vitória aparecendo uma a uma.
class _StarsReveal extends StatelessWidget {
  const _StarsReveal({required this.stars});
  final int stars;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < 3; i++)
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: 380 + i * 260),
            curve: Curves.elasticOut,
            builder: (context, v, _) {
              final on = i < stars;
              final s = on ? v : 1.0;
              return Transform.translate(
                offset: Offset(0, i == 1 ? -8 : 0),
                child: Transform.scale(
                  scale: s,
                  child: Icon(Icons.star_rounded,
                      size: i == 1 ? 64 : 50,
                      color: on ? Palette.coin : Palette.textDim.fade(0.3),
                      shadows: on ? [Shadow(color: Palette.coin.fade(0.6), blurRadius: 16)] : null),
                ),
              );
            },
          ),
      ]);
}

// ------------------------------------------------------------ painel da partida

class _HudLayer extends StatelessWidget {
  const _HudLayer({
    required this.hud,
    required this.banner,
    required this.toast,
    required this.tutorial,
    required this.world,
    required this.campaign,
    required this.onPause,
    required this.onNova,
  });

  final ValueNotifier<_Hud?> hud;
  final ValueNotifier<(String, Color, int)?> banner;
  final ValueNotifier<(String, Color, int)?> toast;
  final ValueNotifier<bool> tutorial;
  final GameWorld world;
  final bool campaign;
  final VoidCallback onPause;
  final VoidCallback onNova;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Positioned.fill(
      child: SafeArea(
        child: Stack(children: [
          // Barra superior.
          Positioned(
            left: Space.sm,
            right: Space.sm,
            top: Space.xs,
            child: ValueListenableBuilder<_Hud?>(
              valueListenable: hud,
              builder: (context, h, _) {
                if (h == null) return const SizedBox();
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    _RoundButton(icon: Icons.pause_rounded, label: t.paused, onTap: onPause),
                    const SizedBox(width: Space.sm),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        for (var i = 0; i < 3; i++)
                          Padding(
                            padding: const EdgeInsets.only(right: 2),
                            child: Icon(Icons.favorite_rounded,
                                size: 18, color: i < h.lives ? Palette.pink : Palette.textDim.fade(0.3)),
                          ),
                      ]),
                      const SizedBox(height: 3),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        for (var i = 0; i < maxPower; i++)
                          Container(
                            width: 7,
                            height: 5,
                            margin: const EdgeInsets.only(right: 2),
                            decoration: BoxDecoration(
                              color: i < h.power ? Palette.pink : Palette.surfaceAlt,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                      ]),
                    ]),
                    const Spacer(),
                    Text(t.number(h.score),
                        style: AppType.number.copyWith(
                            fontSize: 20, shadows: [Shadow(color: Palette.primary.fade(0.6), blurRadius: 10)])),
                    const SizedBox(width: Space.md),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: Space.xs),
                      decoration: BoxDecoration(
                        color: Palette.surface.fade(0.7),
                        borderRadius: BorderRadius.circular(Radii.pill),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const CoinDot(size: 14),
                        const SizedBox(width: 4),
                        Text(t.number(h.coins), style: AppType.bodyStrong.copyWith(color: Palette.coin)),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: Space.sm),
                  if (h.boss != null)
                    _BossBar(name: t.bossNames[h.boss]!, value: h.bossHp / 200, color: Color(world.boss?.def.color ?? 0xFFFF5C7A))
                  else if (campaign && h.waves > 0)
                    _WaveBar(label: t.wave(math.min(h.wave + 1, h.waves), h.waves), value: h.wave / h.waves),
                ]);
              },
            ),
          ),
          // Faixa central (onda, chefe, vitória).
          Positioned.fill(
            child: IgnorePointer(
              child: ValueListenableBuilder<(String, Color, int)?>(
                valueListenable: banner,
                builder: (context, b, _) => b == null
                    ? const SizedBox()
                    : _Banner(key: ValueKey(b.$3), text: b.$1, color: b.$2),
              ),
            ),
          ),
          // Aviso de item coletado.
          Positioned(
            left: 0,
            right: 0,
            top: 96,
            child: IgnorePointer(
              child: ValueListenableBuilder<(String, Color, int)?>(
                valueListenable: toast,
                builder: (context, v, _) =>
                    v == null ? const SizedBox() : _FloatLabel(key: ValueKey(v.$3), text: v.$1, color: v.$2),
              ),
            ),
          ),
          // Dica da primeira partida.
          Positioned(
            left: Space.lg,
            right: Space.lg,
            bottom: 150,
            child: IgnorePointer(
              child: ValueListenableBuilder<bool>(
                valueListenable: tutorial,
                builder: (context, show, _) => AnimatedOpacity(
                  opacity: show ? 1 : 0,
                  duration: Durations2.slow,
                  child: Column(children: [
                    const _SwipeHint(),
                    const SizedBox(height: Space.sm),
                    Text(t.tutorialDrag,
                        textAlign: TextAlign.center,
                        style: AppType.heading.copyWith(shadows: const [Shadow(blurRadius: 8)])),
                    const SizedBox(height: Space.xs),
                    Text(t.tutorialPower,
                        textAlign: TextAlign.center,
                        style: AppType.body.copyWith(color: Palette.pink, shadows: const [Shadow(blurRadius: 8)])),
                  ]),
                ),
              ),
            ),
          ),
          // Botão do especial Nova.
          Positioned(
            right: Space.lg,
            bottom: Space.lg,
            child: ValueListenableBuilder<_Hud?>(
              valueListenable: hud,
              builder: (context, h, _) => _NovaButton(charge: (h?.nova ?? 0) / 40, label: t.nova, onTap: onNova),
            ),
          ),
        ]),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        semanticLabel: label,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Palette.surface.fade(0.75),
            shape: BoxShape.circle,
            border: Border.all(color: Palette.borderStrong),
          ),
          child: Icon(icon, color: Palette.text),
        ),
      );
}

class _WaveBar extends StatelessWidget {
  const _WaveBar({required this.label, required this.value});
  final String label;
  final double value;

  @override
  Widget build(BuildContext context) => Row(children: [
        Text(label.toUpperCase(), style: AppType.label.copyWith(fontSize: 10, color: Palette.textMuted)),
        const SizedBox(width: Space.sm),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: value.clamp(0, 1),
              minHeight: 4,
              backgroundColor: Palette.surfaceAlt.fade(0.7),
              valueColor: const AlwaysStoppedAnimation(Palette.primary),
            ),
          ),
        ),
      ]);
}

class _BossBar extends StatelessWidget {
  const _BossBar({required this.name, required this.value, required this.color});
  final String name;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(name.toUpperCase(), style: AppType.label.copyWith(fontSize: 11, color: color)),
        const SizedBox(height: 3),
        Container(
          height: 10,
          decoration: BoxDecoration(
            color: Palette.surfaceAlt.fade(0.8),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: color.fade(0.5)),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: value.clamp(0, 1),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                gradient: LinearGradient(colors: [color, Color.lerp(color, Colors.white, 0.35)!]),
                boxShadow: [BoxShadow(color: color.fade(0.6), blurRadius: 8)],
              ),
            ),
          ),
        ),
      ]);
}

class _Banner extends StatelessWidget {
  const _Banner({super.key, required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 2000),
        builder: (context, v, _) {
          final opacity = v < 0.15 ? v / 0.15 : (v > 0.8 ? (1 - v) / 0.2 : 1.0);
          final scale = v < 0.15 ? 0.8 + v / 0.15 * 0.2 : 1.0;
          return Center(
            child: Opacity(
              opacity: opacity.clamp(0, 1),
              child: Transform.scale(
                scale: scale,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: Space.md, horizontal: Space.lg),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      color.fade(0),
                      color.fade(0.22),
                      color.fade(0),
                    ]),
                  ),
                  child: Text(
                    text.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: AppType.title.copyWith(
                      color: color,
                      letterSpacing: 2,
                      shadows: [Shadow(color: color.fade(0.8), blurRadius: 16)],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
}

class _FloatLabel extends StatelessWidget {
  const _FloatLabel({super.key, required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1100),
        builder: (context, v, _) => Opacity(
          opacity: (v < 0.7 ? 1.0 : (1 - v) / 0.3).clamp(0, 1),
          child: Transform.translate(
            offset: Offset(0, -18 * v),
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: AppType.heading.copyWith(color: color, shadows: [Shadow(color: color.fade(0.7), blurRadius: 12)]),
            ),
          ),
        ),
      );
}

class _NovaButton extends StatelessWidget {
  const _NovaButton({required this.charge, required this.label, required this.onTap});
  final double charge;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ready = charge >= 1;
    return Semantics(
      button: true,
      label: label,
      enabled: ready,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: ready ? onTap : null,
        child: SizedBox.square(
          dimension: 72,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox.square(
              dimension: 66,
              child: CircularProgressIndicator(
                value: charge.clamp(0, 1),
                strokeWidth: 4,
                backgroundColor: Palette.surfaceAlt.fade(0.8),
                valueColor: AlwaysStoppedAnimation(ready ? Palette.violet : Palette.violet.fade(0.6)),
              ),
            ),
            AnimatedContainer(
              duration: Durations2.base,
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: ready
                    ? const RadialGradient(colors: [Color(0xFFE4D8FF), Palette.violet, Color(0xFF6A4BD8)])
                    : null,
                color: ready ? null : Palette.surface.fade(0.8),
                boxShadow: ready ? [BoxShadow(color: Palette.violet.fade(0.7), blurRadius: 18)] : null,
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.flare_rounded, color: ready ? Palette.onPrimary : Palette.textDim, size: 24),
                Text(label.toUpperCase(),
                    style: AppType.label.copyWith(
                        fontSize: 8, letterSpacing: 0.8, color: ready ? Palette.onPrimary : Palette.textDim)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Mãozinha deslizando de um lado para o outro (dica de controle).
class _SwipeHint extends StatefulWidget {
  const _SwipeHint();

  @override
  State<_SwipeHint> createState() => _SwipeHintState();
}

class _SwipeHintState extends State<_SwipeHint> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Transform.translate(
          offset: Offset((Curves.easeInOut.transform(_c.value) - 0.5) * 120, 0),
          child: const Icon(Icons.touch_app_rounded, size: 44, color: Colors.white),
        ),
      );
}

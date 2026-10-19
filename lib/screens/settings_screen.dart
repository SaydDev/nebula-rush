import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/languages.dart';
import '../services/links.dart';
import '../theme/palette.dart';
import '../theme/tokens.dart';
import '../ui/art_views.dart';
import '../ui/widgets.dart';
import 'language_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _confirmReset = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final app = AppScope.of(context);
    final p = context.profile;
    final s = p.settings;
    final lang = p.language ?? 'en';
    final langName = languages.firstWhere((l) => l.code == lang, orElse: () => languages[1]).nativeName;

    void setSettings(dynamic Function() change) => setState(() => change());

    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xl),
            children: [
              Text(t.settingsTitle, style: AppType.title),
              const SizedBox(height: Space.lg),
              _Group(children: [
                _Row(
                  icon: Icons.translate_rounded,
                  title: t.language,
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(langName, style: AppType.body.copyWith(color: Palette.textMuted)),
                    const Icon(Icons.chevron_right_rounded, color: Palette.textMuted),
                  ]),
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => LanguageScreen(initial: lang))),
                ),
                _Row(
                  icon: Icons.volume_up_rounded,
                  title: t.sound,
                  trailing: Switch(
                    value: s.sound,
                    onChanged: (v) => setSettings(() {
                      app.sfx.enabled = v;
                      app.store.update((p) => p.copyWith(settings: p.settings.copyWith(sound: v)));
                    }),
                  ),
                ),
                _Row(
                  icon: Icons.vibration_rounded,
                  title: t.haptics,
                  trailing: Switch(
                    value: s.haptics,
                    onChanged: (v) => setSettings(() {
                      app.sfx.haptics = v;
                      app.store.update((p) => p.copyWith(settings: p.settings.copyWith(haptics: v)));
                    }),
                  ),
                ),
                _Row(
                  icon: Icons.blur_on_rounded,
                  title: t.shake,
                  trailing: Switch(
                    value: s.shake,
                    onChanged: (v) =>
                        app.store.update((p) => p.copyWith(settings: p.settings.copyWith(shake: v))),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.lg, Space.sm),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const Icon(Icons.touch_app_rounded, color: Palette.primary, size: 22),
                      const SizedBox(width: Space.md),
                      Expanded(child: Text(t.sensitivity, style: AppType.bodyStrong)),
                      Text('${s.sensitivity.toStringAsFixed(1)}×', style: AppType.bodyStrong.copyWith(color: Palette.primary)),
                    ]),
                    Slider(
                      value: s.sensitivity,
                      min: 0.8,
                      max: 1.8,
                      divisions: 10,
                      onChanged: (v) =>
                          app.store.update((p) => p.copyWith(settings: p.settings.copyWith(sensitivity: v))),
                    ),
                  ]),
                ),
              ]),
              const SizedBox(height: Space.lg),
              SectionLabel(t.statsTitle),
              const SizedBox(height: Space.sm),
              _Group(children: [
                _Stat(t.statRuns, t.number(p.stats.runs)),
                _Stat(t.statKills, t.number(p.stats.kills)),
                _Stat(t.statBosses, t.number(p.stats.bosses)),
                _Stat(t.statCoins, t.number(p.stats.coinsEarned)),
                _Stat(t.statTime, t.duration(p.stats.seconds)),
              ]),
              const SizedBox(height: Space.lg),
              SectionLabel(t.aboutTitle),
              const SizedBox(height: Space.sm),
              _Group(children: [
                _Row(icon: Icons.description_outlined, title: t.terms, onTap: () => Links.open(Links.terms(lang))),
                _Row(icon: Icons.shield_outlined, title: t.privacy, onTap: () => Links.open(Links.privacy(lang))),
                if (app.ads.privacyOptionsRequired)
                  _Row(icon: Icons.ads_click_rounded, title: t.adPrivacy, onTap: app.ads.showPrivacyOptions),
                _Row(icon: Icons.folder_shared_outlined, title: t.yourData, onTap: () => Links.open(Links.data(lang))),
                _Row(icon: Icons.mail_outline_rounded, title: t.support, onTap: Links.email),
              ]),
              const SizedBox(height: Space.lg),
              AppButton(
                label: _confirmReset ? t.resetConfirm : t.reset,
                icon: Icons.delete_outline_rounded,
                variant: ButtonVariant.secondary,
                large: false,
                onTap: () {
                  if (!_confirmReset) {
                    setState(() => _confirmReset = true);
                    return;
                  }
                  app.store.update((p) => p.reset());
                  setState(() => _confirmReset = false);
                  showToast(context, t.resetDone);
                },
              ),
              const SizedBox(height: Space.xxl),
              const Center(child: BrandMark(size: 72)),
              const SizedBox(height: Space.sm),
              Center(child: Text('Nebula Rush · ${t.version(appVersion)}', style: AppType.caption.copyWith(color: Palette.textDim))),
              Center(child: Text(t.madeBy(company), style: AppType.caption.copyWith(color: Palette.textDim))),
              Center(child: Text(t.offline, style: AppType.caption.copyWith(color: Palette.mint))),
            ],
          ),
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Panel(
        padding: EdgeInsets.zero,
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, thickness: 1, color: Palette.border),
            children[i],
          ],
        ]),
      );
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, this.trailing, this.onTap});
  final IconData icon;
  final String title;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.xs),
      child: Row(children: [
        Icon(icon, color: Palette.primary, size: 22),
        const SizedBox(width: Space.md),
        Expanded(child: Text(title, style: AppType.bodyStrong)),
        trailing ?? (onTap != null ? const Icon(Icons.open_in_new_rounded, size: 18, color: Palette.textDim) : const SizedBox()),
      ]),
    );
    return onTap == null ? row : Pressable(onTap: onTap, semanticLabel: title, child: row);
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
        child: Row(children: [
          Expanded(child: Text(label, style: AppType.body.copyWith(color: Palette.textMuted))),
          Text(value, style: AppType.bodyStrong),
        ]),
      );
}

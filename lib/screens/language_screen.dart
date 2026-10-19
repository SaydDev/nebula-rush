import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/languages.dart';
import '../theme/palette.dart';
import '../theme/tokens.dart';
import '../ui/art_views.dart';
import '../ui/widgets.dart';

/// Escolha de idioma: na primeira abertura (antes das boas-vindas) e em Ajustes.
class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key, required this.initial, this.firstRun = false});
  final String initial;
  final bool firstRun;

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  late String _selected = widget.initial;

  void _confirm() {
    final store = AppScope.read(context).store;
    store.update((p) => p.copyWith(language: _selected));
    if (!widget.firstRun) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = stringsFor(_selected);
    return Scaffold(
      body: Stack(children: [
        const AppBackground(),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(children: [
                if (!widget.firstRun)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded, color: Palette.text),
                      tooltip: t.back,
                    ),
                  ),
                if (widget.firstRun) ...[
                  const SizedBox(height: Space.xl),
                  const BrandMark(size: 96),
                ],
                const SizedBox(height: Space.md),
                Text(t.languageTitle, style: AppType.title, textAlign: TextAlign.center),
                const SizedBox(height: Space.xs),
                Text(t.languageSubtitle, style: AppType.body.copyWith(color: Palette.textMuted)),
                const SizedBox(height: Space.lg),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
                    itemCount: languages.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Space.sm),
                    itemBuilder: (context, i) {
                      final lang = languages[i];
                      final on = lang.code == _selected;
                      return Pressable(
                        onTap: () => setState(() => _selected = lang.code),
                        semanticLabel: lang.nativeName,
                        child: Panel(
                          highlight: on ? Palette.primary : null,
                          padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
                          child: Row(children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(lang.nativeName, style: AppType.bodyStrong),
                                Text(lang.englishName, style: AppType.caption.copyWith(color: Palette.textDim)),
                              ]),
                            ),
                            Icon(on ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                                color: on ? Palette.primary : Palette.textDim),
                          ]),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.lg),
                  child: SizedBox(
                    width: double.infinity,
                    child: AppButton(label: t.continueLabel, icon: Icons.check_rounded, onTap: _confirm),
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

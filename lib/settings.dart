import 'package:material_ui/material_ui.dart';

import 'l10n/generated/app_localizations.dart';
import 'preferences.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.prefs,
    required this.accent,
    required this.onChanged,
    required this.saveError,
  });

  final Preferences prefs;
  final Color? accent;
  final ValueChanged<Preferences> onChanged;
  final bool saveError;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final brightness = switch (prefs.mode) {
      ThemeMode.system => MediaQuery.platformBrightnessOf(context),
      ThemeMode.dark => Brightness.dark,
      ThemeMode.light => Brightness.light,
    };

    Widget section(IconData icon, String title, Widget content) => Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(26),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            content,
          ],
        ),
      ),
    );

    return SafeArea(
      child: SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (saveError)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      s.prefsError,
                      style: TextStyle(color: colors.error),
                    ),
                  ),
                section(
                  Icons.translate_rounded,
                  s.language,
                  _Choice(
                    labels: {
                      Language.system: s.system,
                      Language.en: 'English',
                      Language.ru: 'Русский',
                    },
                    selected: prefs.language,
                    onChanged: (value) =>
                        onChanged(prefs.copyWith(language: value)),
                  ),
                ),
                const SizedBox(height: 14),
                section(
                  Icons.palette_outlined,
                  s.appearance,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LayoutBuilder(
                        builder: (context, box) {
                          final columns = box.maxWidth >= 630 ? 4 : 2;
                          return Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              for (final style in AppStyle.values)
                                SizedBox(
                                  width:
                                      (box.maxWidth - 10 * (columns - 1)) /
                                      columns,
                                  child: _ThemeTile(
                                    label: switch (style) {
                                      AppStyle.classic => s.standard,
                                      AppStyle.materialYou => 'Material You',
                                      AppStyle.oled => 'OLED',
                                      AppStyle.materialYouOled =>
                                        'Material You OLED',
                                    },
                                    palette: style.palette(brightness, accent),
                                    selected: prefs.style == style,
                                    onTap: () =>
                                        onChanged(prefs.copyWith(style: style)),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      if (accent == null && prefs.style.dynamicColors)
                        Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Text(
                            s.noAccent,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                section(
                  Icons.brightness_6_outlined,
                  s.brightness,
                  prefs.style.oledBlack
                      ? Text(
                          s.oledMode,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        )
                      : _Choice(
                          labels: {
                            ThemeMode.system: s.system,
                            ThemeMode.light: s.lightTheme,
                            ThemeMode.dark: s.darkTheme,
                          },
                          selected: prefs.mode,
                          onChanged: (value) =>
                              onChanged(prefs.copyWith(mode: value)),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Choice<T extends Object> extends StatelessWidget {
  const _Choice({
    required this.labels,
    required this.selected,
    required this.onChanged,
  });
  final Map<T, String> labels;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final vertical =
          box.maxWidth < 280 * MediaQuery.textScalerOf(context).scale(14) / 14;
      return SegmentedButton<T>(
        direction: vertical ? Axis.vertical : Axis.horizontal,
        expandedInsets: vertical ? null : EdgeInsets.zero,
        showSelectedIcon: false,
        style: const ButtonStyle(
          padding: WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          ),
        ),
        segments: [
          for (final entry in labels.entries)
            ButtonSegment(
              value: entry.key,
              label: Text(entry.value, textAlign: TextAlign.center),
            ),
        ],
        selected: {selected},
        onSelectionChanged: (values) => onChanged(values.single),
      );
    },
  );
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.label,
    required this.palette,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final ColorScheme palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final border = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(
        color: selected ? colors.primary : colors.outlineVariant,
        width: selected ? 2 : 1,
      ),
    );
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? colors.primaryContainer : colors.surface,
        shape: border,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: Column(
              children: [
                Ink(
                  height: 74,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: palette.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ExcludeSemantics(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.play_circle_fill_rounded,
                              color: palette.primary,
                              size: 34,
                            ),
                            const SizedBox(height: 8),
                            FractionallySizedBox(
                              widthFactor: .68,
                              child: LinearProgressIndicator(
                                value: .42,
                                color: palette.primary,
                                backgroundColor:
                                    palette.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                        if (selected)
                          Positioned(
                            top: 5,
                            right: 5,
                            child: Icon(
                              Icons.check_circle,
                              color: palette.primary,
                              size: 18,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Center(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: selected
                            ? colors.onPrimaryContainer
                            : colors.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

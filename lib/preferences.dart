import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

enum Language {
  system(null),
  en(Locale('en')),
  ru(Locale('ru'));

  const Language(this.locale);
  final Locale? locale;
}

enum AppStyle {
  classic,
  materialYou,
  oled,
  materialYouOled;

  bool get oledBlack => this == oled || this == materialYouOled;
  bool get dynamicColors => this == materialYou || this == materialYouOled;

  ColorScheme palette(Brightness brightness, Color? accent) {
    final colors = ColorScheme.fromSeed(
      seedColor: dynamicColors
          ? (accent ?? const Color(0xff00796b))
          : const Color(0xff6750bc),
      brightness: oledBlack ? Brightness.dark : brightness,
    );
    if (!oledBlack) return colors;
    return colors.copyWith(
      surface: Colors.black,
      surfaceDim: Colors.black,
      surfaceContainerLowest: Colors.black,
      surfaceContainerLow: Colors.black,
      surfaceContainer: const Color(0xff101010),
      surfaceContainerHigh: const Color(0xff181818),
      surfaceContainerHighest: const Color(0xff222222),
    );
  }
}

class Preferences {
  const Preferences({
    this.language = Language.system,
    this.style = AppStyle.classic,
    this.mode = ThemeMode.system,
  });

  final Language language;
  final AppStyle style;
  final ThemeMode mode;

  Preferences copyWith({
    Language? language,
    AppStyle? style,
    ThemeMode? mode,
  }) => Preferences(
    language: language ?? this.language,
    style: style ?? this.style,
    mode: mode ?? this.mode,
  );

  ThemeData theme(Brightness brightness, Color? accent) {
    final colors = style.palette(brightness, accent);
    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      scaffoldBackgroundColor: colors.surfaceContainerLow,
      navigationBarTheme: style.oledBlack
          ? const NavigationBarThemeData(
              backgroundColor: Colors.black,
              elevation: 0,
            )
          : null,
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
      ),
    );
  }

  static Preferences read(File? file) {
    if (file == null || !file.existsSync()) return const Preferences();
    try {
      final values = jsonDecode(file.readAsStringSync());
      if (values is Map) {
        return Preferences(
          language:
              Language.values.asNameMap()[values['language']] ??
              Language.system,
          style:
              AppStyle.values.asNameMap()[values['style']] ?? AppStyle.classic,
          mode:
              ThemeMode.values.asNameMap()[values['mode']] ?? ThemeMode.system,
        );
      }
    } on FormatException {
      // Ignore damaged data and allow the next change to repair it.
    } on FileSystemException {
      // Preferences are optional.
    }
    return const Preferences();
  }

  bool save(File? file) {
    if (file == null) return false;
    try {
      final temp = File('${file.path}.$pid.tmp');
      temp.writeAsStringSync(
        jsonEncode({
          'language': language.name,
          'style': style.name,
          'mode': mode.name,
        }),
      );
      temp.renameSync(file.path);
      return true;
    } on FileSystemException {
      return false;
    }
  }
}

Future<File?> preferencesFile() async {
  try {
    final directory = await getApplicationSupportDirectory();
    return File(p.join(directory.path, 'settings.json'));
  } on Exception {
    return null;
  }
}

Future<Color?> systemAccent() async {
  try {
    final rgb = await const MethodChannel('blackbar/appearance')
        .invokeMethod<int>('accent');
    return rgb == null ? null : Color(0xff000000 | (rgb & 0x00ffffff));
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
}

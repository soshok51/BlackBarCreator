import 'dart:io';
import 'dart:math' as math;

import 'package:file_saver/file_saver.dart';
import 'package:material_ui/material_ui.dart' hide Clip;
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:intl/intl.dart' show NumberFormat;

import 'l10n/generated/app_localizations.dart';

import 'art.dart';
import 'format.dart';
import 'compress.dart';
import 'video.dart';
import 'preferences.dart';
import 'settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final file = await preferencesFile();
  runApp(
    BlackBarCreator(
      initial: Preferences.read(file),
      initialAccent: await systemAccent(),
      onSave: (value) => value.save(file),
    ),
  );
}

class BlackBarCreator extends StatefulWidget {
  const BlackBarCreator({
    super.key,
    this.initial = const Preferences(),
    this.initialAccent,
    this.onSave,
  });
  final Preferences initial;
  final Color? initialAccent;
  final bool Function(Preferences)? onSave;

  @override
  State<BlackBarCreator> createState() => _AppState();
}

class _AppState extends State<BlackBarCreator> with WidgetsBindingObserver {
  late Preferences prefs = widget.initial;
  late Color? accent = widget.initialAccent;
  int tab = 0;
  bool saveError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refreshAccent();
  }

  Future<void> refreshAccent() async {
    final color = await systemAccent();
    if (mounted && color != accent) setState(() => accent = color);
  }

  void update(Preferences next) {
    final saved = widget.onSave?.call(next) ?? true;
    setState(() {
      prefs = next;
      saveError = !saved;
    });
  }

  void select(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => tab = index);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'BlackBarCreator',
    debugShowCheckedModeBanner: false,
    theme: prefs.theme(Brightness.light, accent),
    darkTheme: prefs.theme(Brightness.dark, accent),
    themeMode: prefs.style.oledBlack ? ThemeMode.dark : prefs.mode,
    locale: prefs.language.locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(builder: home),
  );

  Widget home(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && tab != 0) select(0);
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          titleSpacing: 18,
          centerTitle: false,
          title: Row(
            children: [
              const Mark(size: 34),
              const SizedBox(width: 11),
              Flexible(
                child: FittedBox(
                  child: Text(
                    tab == 0 ? 'BlackBarCreator' : strings.settings,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.7,
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: strings.about,
              icon: const Icon(Icons.info_outline_rounded),
              onPressed: () => showAboutDialog(
                context: context,
                applicationName: 'BlackBarCreator',
                applicationIcon: const Mark(),
                applicationVersion: '1.5.0',
                applicationLegalese: '© 2026 soshok51 · GPL-3.0',
                children: [
                  Text(strings.aboutText),
                  const SizedBox(height: 12),
                  const SelectableText('github.com/soshok51/BlackBarCreator'),
                ],
              ),
            ),
            const SizedBox(width: 10),
          ],
        ),
        body: IndexedStack(
          index: tab,
          sizing: StackFit.expand,
          children: [
            const Editor(),
            SettingsPage(
              prefs: prefs,
              accent: accent,
              onChanged: update,
              saveError: saveError,
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          height: 68,
          selectedIndex: tab,
          onDestinationSelected: select,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.movie_outlined),
              selectedIcon: const Icon(Icons.movie_rounded),
              label: strings.editor,
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings_rounded),
              label: strings.settings,
            ),
          ],
        ),
      ),
    );
  }
}

class Editor extends StatefulWidget {
  const Editor({super.key});
  @override
  State<Editor> createState() => _EditorState();
}

enum _Phase {
  opening,
  preparing,
  processing,
  analyzing,
  compressing,
  adjusting,
  saving,
  cancelling,
}

String formatFileSize(AppLocalizations strings, int bytes) {
  final mb = bytes >= 1000000;
  final value = NumberFormat(
    '0.0',
    strings.localeName,
  ).format(bytes / (mb ? 1000000 : 1000));
  return mb ? strings.megabytes(value) : strings.kilobytes(value);
}

class _EditorState extends State<Editor> {
  AppLocalizations get strings => AppLocalizations.of(context);

  String get status => switch (phase) {
    _Phase.opening => strings.opening,
    _Phase.preparing => strings.preparing,
    _Phase.processing => strings.processing,
    _Phase.analyzing => strings.analyzing,
    _Phase.compressing => strings.compressing,
    _Phase.adjusting => strings.adjusting,
    _Phase.saving => strings.saving,
    _Phase.cancelling => strings.cancelling,
  };

  final width = TextEditingController(text: '1080');
  final height = TextEditingController(text: '1920');
  Preset? preset = Preset.vertical;
  int edge = 0;
  Clip? clip;
  Encoding? job;
  bool busy = false;
  double? progress;
  _Phase phase = _Phase.opening;
  File? rendered;

  Pixels get source => clip?.size ?? (width: 1920, height: 1080);
  bool get native => preset != null && edge == 0;
  Pixels get target => preset == null
      ? (
          width: int.tryParse(width.text) ?? 0,
          height: int.tryParse(height.text) ?? 0,
        )
      : native
      ? preset!.expand(source)
      : preset!.at(edge);
  ColorScheme get colors => Theme.of(context).colorScheme;
  TextTheme get fonts => Theme.of(context).textTheme;

  @override
  void dispose() {
    width.dispose();
    height.dispose();
    job?.cancel();
    discard();
    super.dispose();
  }

  void discard() {
    final temp = rendered?.parent;
    rendered = null;
    if (temp != null) clean(temp);
  }

  Future<void> clean(Directory temp) async {
    try {
      await temp.delete(recursive: true);
    } on FileSystemException {
      // The OS may have purged temporary files already.
    }
  }

  void change(VoidCallback action) {
    discard();
    setState(action);
  }

  void notify(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> report(String title, Object error) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        scrollable: true,
        content: SelectableText(switch (error) {
          VideoFailure.noAccess => strings.noAccess,
          VideoFailure.noTrack => strings.noTrack,
          VideoFailure.noMetadata => strings.noMetadata,
          PlatformException(code: 'busy') => strings.pickerBusy,
          FormatException(:final message) => message,
          _ => '$error',
        }),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(strings.close),
          ),
        ],
      ),
    );
  }

  Future<void> pick() async {
    setState(() {
      busy = true;
      phase = _Phase.opening;
    });
    try {
      final next = await Clip.pick(strings.video);
      if (!mounted || next == null) return;
      if (next.budget.matchingCodec == null) {
        final codec =
            next.budget.sourceCodec?.toUpperCase() ?? strings.unknownCodec;
        final useAvc = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(strings.fallbackTitle),
            content: Text(strings.fallbackMessage(codec)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(strings.useAvc),
              ),
            ],
          ),
        );
        if (!mounted || useAvc != true) return;
      }
      change(() => clip = next);
    } catch (e) {
      if (!mounted) return;
      await report(strings.openFailed, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> export() async {
    if (busy || clip == null || !target.valid) return;
    final input = clip!;
    final size = target;
    final name =
        '${p.basenameWithoutExtension(input.file.name)}_${size.width}x${size.height}';
    setState(() {
      busy = true;
      progress = null;
      phase = _Phase.preparing;
    });
    Directory? temp;
    try {
      if (rendered == null || !await rendered!.exists()) {
        temp = await Directory.systemTemp.createTemp('blackbar-export-');
        final output = File(p.join(temp.path, 'video.mp4'));
        final current = Encoding();
        if (!mounted) return;
        setState(() {
          job = current;
          phase = _Phase.processing;
        });
        final success = await compress(
          open: input.file.open,
          output: output,
          target: size,
          nativeSize: native ? input.size : null,
          budget: input.budget,
          execute: (args, stage) async {
            if (!mounted || current.cancelled) return false;
            setState(() {
              phase = switch (stage) {
                1 => _Phase.analyzing,
                2 => _Phase.compressing,
                _ => _Phase.adjusting,
              };
              progress = stage == 2 ? 0.35 : 0;
            });
            return current.run(args, input.duration, (value) {
              if (mounted) {
                setState(
                  () => progress = switch (stage) {
                    1 => value * .35,
                    2 => .35 + value * .65,
                    _ => value,
                  },
                );
              }
            });
          },
        );
        if (!mounted) return;
        if (!success || current.cancelled) {
          notify(strings.exportCancelled);
          return;
        }
        rendered = output;
        temp = null;
      }
      if (!mounted) return;
      setState(() {
        job = null;
        phase = _Phase.saving;
        progress = null;
      });
      final actual = await rendered!.length();
      if (!mounted) return;
      final result = await FileSaver.instance.saveAs(
        name: name,
        filePath: rendered!.path,
        fileExtension: 'mp4',
        mimeType: MimeType.mp4Video,
        dialogTitle: strings.saveVideo,
      );
      if (!mounted) return;
      if (result != null && result.isNotEmpty) {
        discard();
        notify(
          strings.saved(
            formatFileSize(strings, input.budget.bytes),
            formatFileSize(strings, actual),
          ),
        );
      } else {
        notify(strings.retrySave);
      }
    } catch (e) {
      if (!mounted) return;
      await report(
        rendered == null ? strings.processingError : strings.saveError,
        e,
      );
    } finally {
      if (temp != null) await clean(temp);
      if (mounted) {
        setState(() {
          busy = false;
          job = null;
          progress = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, bounds) {
          final wide = bounds.maxWidth >= 860;
          final gap = wide ? 24.0 : 14.0;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(gap, 10, gap, gap),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: preview(
                              (bounds.maxHeight - 200).clamp(372, 624),
                            ),
                          ),
                          SizedBox(width: gap),
                          SizedBox(
                            width: math.min(460, bounds.maxWidth * .47),
                            child: controls(),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          preview((bounds.maxHeight * .27).clamp(168, 360)),
                          SizedBox(height: gap),
                          controls(),
                        ],
                      ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget preview(double h) {
    final aspect = target.valid ? target.aspect : source.aspect;
    final input = clip;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        children: [
          Container(
            height: h,
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Stack(
              children: [
                Center(
                  child: AspectRatio(
                    aspectRatio: aspect,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        color: Colors.black,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x350f0822),
                            blurRadius: 16,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: source.aspect,
                          child: input == null
                              ? CustomPaint(painter: Landscape())
                              : input.frame == null
                              ? const ColoredBox(
                                  color: Color(0xff494455),
                                  child: Center(
                                    child: Icon(
                                      Icons.movie_outlined,
                                      color: Colors.white,
                                    ),
                                  ),
                                )
                              : Image.memory(input.frame!, fit: BoxFit.fill),
                        ),
                      ),
                    ),
                  ),
                ),
                if (input == null)
                  Positioned(
                    top: 0,
                    left: 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.surface.withValues(alpha: .92),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Text(strings.sample, style: fonts.labelMedium),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: input == null
                ? FilledButton.tonalIcon(
                    onPressed: busy ? null : pick,
                    icon: const Icon(Icons.video_file_outlined),
                    label: Text(strings.selectVideo),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                    ),
                  )
                : Row(
                    children: [
                      Icon(Icons.movie_outlined, color: colors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              input.file.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: fonts.titleSmall,
                            ),
                            Text(
                              '${source.label}  ·  ${Duration(seconds: input.duration.round()).toString().split('.').first}',
                              style: fonts.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: strings.replaceVideo,
                        onPressed: busy ? null : pick,
                        icon: const Icon(Icons.sync_rounded),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget controls() {
    final custom = preset == null;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(26),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings.aspectRatio,
              style: fonts.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, box) {
                final columns = box.maxWidth >= 286
                    ? 4
                    : box.maxWidth >= 248
                    ? 3
                    : 2;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final item in [...Preset.values, null])
                      SizedBox(
                        width: (box.maxWidth - 8 * (columns - 1)) / columns,
                        child: formatButton(item),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 22),
            if (custom)
              Row(
                children: [
                  dimension(width, strings.width),
                  IconButton(
                    onPressed: busy
                        ? null
                        : () => change(() {
                            final first = width.text;
                            width.text = height.text;
                            height.text = first;
                          }),
                    tooltip: strings.swap,
                    icon: const Icon(Icons.swap_horiz_rounded),
                  ),
                  dimension(height, strings.height),
                ],
              )
            else
              DropdownButtonFormField<int>(
                decoration: InputDecoration(labelText: strings.resolution),
                initialValue: edge,
                isExpanded: true,
                items: [
                  for (final n in [0, 1080, 720, 1440, 2160])
                    DropdownMenuItem(
                      value: n,
                      child: Text(
                        n == 0 ? strings.barsOnly : '${preset!.at(n).label} px',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: busy ? null : (value) => change(() => edge = value!),
              ),
            const SizedBox(height: 18),
            Text(
              clip == null
                  ? strings.sizeHint
                  : strings.targetSize(
                      formatFileSize(strings, clip!.budget.bytes),
                    ),
              style: fonts.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            if (!target.valid)
              Text(
                custom ? strings.invalidSize : strings.tooLarge,
                style: fonts.bodyMedium?.copyWith(color: colors.error),
              )
            else
              Row(
                children: [
                  Icon(
                    Icons.aspect_ratio_rounded,
                    color: colors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${target.label}  ·  MP4  ·  ${clip?.budget.outputCodec.label ?? strings.sourceCodec}',
                      style: fonts.labelLarge,
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 18),
            if (busy) ...[
              LinearProgressIndicator(
                value: progress,
                borderRadius: BorderRadius.circular(12),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$status${progress == null ? '' : '  ${(progress! * 100).floor()}%'}',
                    ),
                  ),
                  if (job != null)
                    TextButton(
                      onPressed: job!.cancelled
                          ? null
                          : () async {
                              final active = job!;
                              try {
                                await active.cancel();
                                if (mounted && job == active) {
                                  setState(() => phase = _Phase.cancelling);
                                }
                              } catch (e) {
                                if (!mounted) return;
                                await report(strings.cancelError, e);
                              }
                            },
                      child: Text(strings.cancelExport),
                    ),
                ],
              ),
            ] else
              FilledButton.icon(
                onPressed: clip != null && target.valid ? export : null,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 54)),
                icon: const Icon(Icons.save_alt_rounded),
                label: Text(
                  rendered == null ? strings.exportMp4 : strings.saveMp4,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget dimension(TextEditingController controller, String label) => Expanded(
    child: TextField(
      controller: controller,
      enabled: !busy,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(4),
      ],
      decoration: InputDecoration(labelText: label),
      onChanged: (_) => change(() {}),
    ),
  );

  Widget formatButton(Preset? item) {
    final selected = item == preset;
    final tint = selected ? colors.onPrimaryContainer : colors.onSurfaceVariant;
    final ratio = item == null ? 1.0 : item.x / item.y;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? colors.primaryContainer : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: busy
              ? null
              : () => change(() {
                  if (item == null && preset != null) {
                    final current = target;
                    width.text = '${current.width}';
                    height.text = '${current.height}';
                  }
                  preset = item;
                }),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              children: [
                SizedBox(
                  height: 25,
                  child: Center(
                    child: item == null
                        ? Icon(Icons.tune_rounded, size: 22, color: tint)
                        : Container(
                            width: 24 * math.min(1.0, ratio),
                            height: 24 * math.min(1.0, 1 / ratio),
                            decoration: BoxDecoration(
                              border: Border.all(width: 1.8, color: tint),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  item?.label ?? strings.custom,
                  style: fonts.labelLarge?.copyWith(color: tint),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

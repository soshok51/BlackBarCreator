import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffmpeg_kit_flutter_new_min_gpl/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min_gpl/ffmpeg_session.dart';
import 'package:ffmpeg_kit_flutter_new_min_gpl/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min_gpl/return_code.dart';
import 'package:file_selector/file_selector.dart';
import 'package:path/path.dart' as p;

import 'format.dart';

class Clip {
  const Clip(this.file, this.size, this.duration, this.frame);
  final XFile file;
  final Pixels size;
  final double duration;
  final Uint8List? frame;

  static Future<Clip?> pick() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'Видео',
          extensions: [
            'mp4',
            'mov',
            'mkv',
            'avi',
            'webm',
            'm4v',
            'ts',
            '3gp',
            'mpeg',
            'mpg',
          ],
          mimeTypes: ['video/*'],
          uniformTypeIdentifiers: [
            'public.movie',
            'org.matroska.mkv',
            'org.webmproject.webm',
          ],
        ),
      ],
    );
    if (file == null) return null;
    final probe = await FFprobeKit.getMediaInformation(file.path);
    final media = probe.getMediaInformation();
    final video = media
        ?.getStreams()
        .where(
          (s) =>
              s.getType() == 'video' &&
              s.getProperty('disposition')?['attached_pic'] != 1,
        )
        .firstOrNull;
    if (video == null ||
        (video.getWidth() ?? 0) <= 0 ||
        (video.getHeight() ?? 0) <= 0) {
      throw const FormatException('Не удалось прочитать видеодорожку.');
    }
    final sideData = video.getProperty('side_data_list') as List? ?? [];
    final rotation =
        sideData
            .whereType<Map>()
            .map((e) => e['rotation'])
            .whereType<num>()
            .firstOrNull
            ?.round() ??
        int.tryParse('${video.getTags()?['rotate']}') ??
        0;
    final size = displaySize(
      video.getWidth()!,
      video.getHeight()!,
      video.getSampleAspectRatio(),
      rotation,
    );
    final seconds = double.tryParse(media?.getDuration() ?? '') ?? 0;
    final temp = await Directory.systemTemp.createTemp('blackbar-preview-');
    try {
      final jpg = File(p.join(temp.path, 'preview.jpg'));
      for (final seek in [if (seconds > 0.5) (seconds * .1).clamp(0, 5), 0]) {
        final preview = await FFmpegKit.executeWithArguments([
          '-hide_banner',
          '-nostdin',
          '-y',
          if (seek > 0) ...['-ss', '$seek'],
          '-i',
          file.path,
          '-map',
          '0:V:0',
          '-frames:v',
          '1',
          '-vf',
          'scale=960:960:force_original_aspect_ratio=decrease:reset_sar=1',
          '-q:v',
          '3',
          '-update',
          '1',
          jpg.path,
        ]);
        if (ReturnCode.isSuccess(await preview.getReturnCode()) &&
            await jpg.exists()) {
          return Clip(file, size, seconds, await jpg.readAsBytes());
        }
      }
      return Clip(file, size, seconds, null);
    } finally {
      await temp.delete(recursive: true);
    }
  }
}

class Encoding {
  int? _session;
  bool cancelled = false;

  Future<void> cancel() async {
    cancelled = true;
    if (_session != null) await FFmpegKit.cancel(_session);
  }

  Future<bool> run(
    List<String> args,
    double duration,
    void Function(double) onProgress,
  ) async {
    final done = Completer<FFmpegSession>();
    final session = await FFmpegKit.executeWithArgumentsAsync(
      args,
      done.complete,
      null,
      (stats) {
        if (!cancelled && !done.isCompleted && duration > 0) {
          onProgress((stats.getTime() / (duration * 1000)).clamp(0, .999));
        }
      },
    );
    _session = session.getSessionId();
    if (cancelled) await cancel();
    final result = await done.future;
    _session = null;
    final code = await result.getReturnCode();
    if (cancelled || ReturnCode.isCancel(code)) return false;
    if (!ReturnCode.isSuccess(code)) {
      final log = (await result.getOutput() ?? '').trim().split('\n');
      throw FormatException(
        log.skip(log.length > 6 ? log.length - 6 : 0).join('\n'),
      );
    }
    return true;
  }
}

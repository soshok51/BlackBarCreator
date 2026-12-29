// Run with dart run tool/check.dart on a host with FFmpeg and ffprobe.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:black_bar_creator/compress.dart';

import 'package:black_bar_creator/format.dart';

Future<String> run(String cmd, List<String> args) async {
  final result = await Process.run(cmd, args);
  if (result.exitCode != 0) throw StateError('${result.stderr}');
  return result.stdout as String;
}

Future<void> convert(
  String source,
  String result,
  Pixels target,
  Pixels? nativeSize,
) async {
  final info = jsonDecode(
    await run('ffprobe', [
      '-v',
      'error',
      '-show_format',
      '-show_streams',
      '-of',
      'json',
      source,
    ]),
  );
  final audio = (info['streams'] as List)
      .where((e) => e['codec_type'] == 'audio')
      .firstOrNull;
  final video = (info['streams'] as List).firstWhere(
    (e) => e['codec_type'] == 'video',
  );
  final budget = Budget(
    await File(source).length(),
    double.parse(info['format']['duration']),
    sourceCodec: video['codec_name'],
    audioCodec: audio?['codec_name'],
    audioBps: int.tryParse(audio?['bit_rate'] ?? ''),
    tenBit: video['pix_fmt'].toString().contains('10le'),
  );
  await compress(
    open: () async => source,
    output: File(result),
    target: target,
    nativeSize: nativeSize,
    budget: budget,
    execute: (args, stage) async {
      await run('ffmpeg', args);
      return true;
    },
  );
}

Future<void> main() async {
  final dir = await Directory.systemTemp.createTemp('blackbar-check-');
  try {
    final original = "${dir.path}/Клип '1'.mp4";
    final portrait = '${dir.path}/rotated.mp4';
    await run('ffmpeg', [
      '-f',
      'lavfi',
      '-i',
      'color=c=white:size=320x180:rate=10',
      '-f',
      'lavfi',
      '-i',
      'sine=frequency=440',
      '-t',
      '1',
      '-c:v',
      'libx264',
      '-c:a',
      'aac',
      original,
    ]);
    await run('ffmpeg', [
      '-display_rotation',
      '90',
      '-i',
      original,
      '-an',
      '-c:v',
      'copy',
      portrait,
    ]);
    final anamorphic = '${dir.path}/anamorphic.mp4';
    await run('ffmpeg', [
      '-i',
      original,
      '-an',
      '-vf',
      'setsar=3/4',
      '-c:v',
      'libx264',
      anamorphic,
    ]);
    const inputSize = (width: 320, height: 180);
    for (final (source, target, nativeSize, rectangle) in [
      (anamorphic, (width: 400, height: 300), null, '400:300:0:0'),
      (original, Preset.square.expand(inputSize), inputSize, '320:180:0:70'),
      (original, (width: 478, height: 352), null, '478:268:0:42'),
      (original, (width: 180, height: 320), null, '180:102:0:108'),
      (portrait, (width: 320, height: 180), null, '102:180:108:0'),
      (
        original,
        (width: 444, height: 444),
        (width: 320, height: 180),
        '320:180:62:132',
      ),
      (original, (width: 512, height: 288), null, '512:288:0:0'),
    ]) {
      final result = '${dir.path}/out-${target.width}x${target.height}.mp4';
      await convert(source, result, target, nativeSize);
      final streams =
          jsonDecode(
                await run('ffprobe', [
                  '-v',
                  'error',
                  '-show_streams',
                  '-of',
                  'json',
                  result,
                ]),
              )['streams']
              as List;
      final v = streams.first;
      if (v['width'] != target.width ||
          v['height'] != target.height ||
          v['sample_aspect_ratio'] != '1:1' ||
          v['codec_name'] != 'h264' ||
          streams.length != (source == original ? 2 : 1) ||
          (streams.length > 1 && streams.last['codec_name'] != 'aac')) {
        throw StateError('$streams');
      }
      final pixels =
          (await Process.run('ffmpeg', [
                '-v',
                'error',
                '-i',
                result,
                '-frames:v',
                '1',
                '-pix_fmt',
                'gray',
                '-f',
                'rawvideo',
                '-',
              ], stdoutEncoding: null)).stdout
              as List<int>;
      final [w, h, x, y] = rectangle.split(':').map(int.parse).toList();
      for (int i = 0; i < target.width * target.height; i++) {
        final cx = i % target.width, cy = i ~/ target.width;
        final inside = cx >= x && cx < x + w && cy >= y && cy < y + h;
        if (inside ? pixels[i] < 230 : pixels[i] > 20) {
          throw StateError('Unexpected pixel $cx,$cy at ${target.label}');
        }
      }
      stdout.writeln(
        'OK ${target.label}, picture $rectangle, ${streams.length} streams',
      );
    }
    // Measure luma PSNR on decoded pictures after removing
    // only the added bars, plus the original compressed audio packets.
    for (final format in ['yuv420p', 'yuv420p10le', 'yuv422p', 'yuv444p']) {
      final input = '${dir.path}/source-$format.mp4';
      final output = '${dir.path}/padded-$format.mp4';
      await run('ffmpeg', [
        '-f',
        'lavfi',
        '-i',
        'testsrc2=s=320x180:r=15,format=$format',
        '-f',
        'lavfi',
        '-i',
        'sine=frequency=523',
        '-t',
        '5',
        '-c:v',
        'libx264',
        '-c:a',
        'aac',
        input,
      ]);
      await convert(input, output, Preset.square.expand(inputSize), inputSize);
      final ratio =
          (await File(output).length()) / (await File(input).length());
      if (ratio > 1.03 || ratio < .8) throw StateError('Size ratio $ratio');
      Future<List<int>> extract(String path, bool video) async {
        final data = await Process.run('ffmpeg', [
          '-v',
          'error',
          '-i',
          path,
          if (video) ...[
            '-map',
            '0:v:0',
            if (path == output) ...['-vf', 'crop=320:180:0:70'],
            '-pix_fmt',
            'gray',
            '-fps_mode',
            'passthrough',
            '-f',
            'rawvideo',
          ] else ...[
            '-map',
            '0:a:0',
            '-c:a',
            'copy',
            '-f',
            'adts',
          ],
          '-',
        ], stdoutEncoding: null);
        if (data.exitCode != 0) throw StateError('${data.stderr}');
        return data.stdout as List<int>;
      }

      for (final video in [true, false]) {
        final originalBytes = await extract(input, video);
        final actual = await extract(output, video);
        if (originalBytes.isEmpty || actual.length != originalBytes.length) {
          throw StateError('Length mismatch in $format (video=$video)');
        }
        var squaredError = 0;
        for (int i = 0; i < actual.length; i++) {
          final diff = actual[i] - originalBytes[i];
          squaredError += diff * diff;
        }
        if (video) {
          final psnr =
              10 *
              math.log(255 * 255 * actual.length / squaredError) /
              math.ln10;
          stdout.writeln(
            'OK $format: ${await File(input).length()} → ${await File(output).length()} bytes, ${(ratio * 100).toStringAsFixed(1)}%, PSNR ${psnr.toStringAsFixed(2)} dB',
          );
          if (psnr < 32) throw StateError('PSNR too low: $psnr');
        } else if (squaredError != 0) {
          throw StateError('AAC packets changed');
        }
      }
    }
    for (final (codec, fmt) in [
      (VideoCodec.hevc, 'yuv420p'),
      (VideoCodec.hevc, 'yuv420p10le'),
      (VideoCodec.mpeg4, 'yuv420p'),
    ]) {
      final input = '${dir.path}/Клип ${codec.id} $fmt.mp4';
      final output = '${dir.path}/Результат ${codec.id} $fmt.mp4';
      await run('ffmpeg', [
        '-f',
        'lavfi',
        '-i',
        'testsrc2=s=320x180:r=25,format=$fmt',
        '-f',
        'lavfi',
        '-i',
        'sine=frequency=523',
        '-t',
        '4',
        '-c:v',
        codec.encoder,
        '-b:v',
        '350k',
        '-c:a',
        'aac',
        input,
      ]);
      await convert(input, output, Preset.square.expand(inputSize), inputSize);
      final streams =
          jsonDecode(
                await run('ffprobe', [
                  '-v',
                  'error',
                  '-show_streams',
                  '-of',
                  'json',
                  output,
                ]),
              )['streams']
              as List;
      final v = streams.first;
      if (v['codec_name'] != codec.id ||
          v['width'] != 320 ||
          v['height'] != 320 ||
          v['nb_frames'] != '100' ||
          streams.last['codec_name'] != 'aac' ||
          (codec == VideoCodec.hevc && v['codec_tag_string'] != 'hvc1')) {
        throw StateError('Unexpected streams: $streams');
      }
      final ratio =
          (await File(output).length()) / (await File(input).length());
      stdout.writeln(
        'OK ${codec.id} $fmt → ${v['codec_name']} ${v['pix_fmt']} ${v['codec_tag_string']}, 100 frames, ${(ratio * 100).toStringAsFixed(1)}%',
      );
    }
  } finally {
    await dir.delete(recursive: true);
  }
}

import 'dart:io';
import 'dart:math' as math;

import 'format.dart';

enum VideoCodec {
  avc('h264', 'H.264', 'libx264'),
  hevc('hevc', 'HEVC (H.265)', 'libx265'),
  mpeg4('mpeg4', 'MPEG-4 Part 2', 'mpeg4');

  const VideoCodec(this.id, this.label, this.encoder);
  final String id, label, encoder;

  static VideoCodec? fromProbe(String? name) {
    return switch (name?.toLowerCase()) {
      'h264' || 'avc1' || 'avc' => avc,
      'hevc' || 'h265' || 'hvc1' || 'hev1' => hevc,
      'mpeg4' => mpeg4,
      _ => null,
    };
  }
}

/// The target includes the first audio track, MP4 index and headers.
class Budget {
  const Budget(
    this.bytes,
    this.seconds, {
    this.sourceCodec,
    this.audioCodec,
    this.audioBps,
    this.tenBit = false,
  });
  final int bytes;
  final double seconds;
  final String? sourceCodec;
  VideoCodec? get matchingCodec => VideoCodec.fromProbe(sourceCodec);
  VideoCodec get outputCodec => matchingCodec ?? VideoCodec.avc;
  final String? audioCodec;
  final int? audioBps;
  final bool tenBit;
  bool get copyAudio => audioCodec == 'aac' || audioCodec == 'mp3';
  int get totalBps => (bytes * 8 / seconds).floor();
  int get soundBps {
    if (audioCodec == null) return 0;
    if (copyAudio && (audioBps ?? 0) > 0) return audioBps!;
    return (totalBps ~/ 5).clamp(32000, 160000);
  }

  int get videoKbps {
    final overhead = (1400 * 8 / seconds + 7500).ceil();
    final remaining = totalBps - soundBps;
    return math.max(
      10,
      ((remaining - math.min(remaining * .15, overhead)) * .993 / 1000).floor(),
    );
  }

  int adjustedRate(int kbps, int actualBytes) {
    final excess = actualBytes - bytes;
    if (excess <= 0) return kbps;
    return math.max(10, ((kbps - excess * 8 / seconds / 1000) * .985).floor());
  }
}

String fileSize(int bytes) => bytes >= 1000000
    ? '${(bytes / 1000000).toStringAsFixed(1)} МБ'
    : '${(bytes / 1000).toStringAsFixed(1)} КБ';

/// All passes read the original. Reusing the motion analysis avoids a third
/// full analysis when the actual muxed size needs a correction.
Future<bool> compress({
  required Future<String> Function() open,
  required File output,
  required Pixels target,
  required Pixels? nativeSize,
  required Budget budget,
  required Future<bool> Function(List<String> args, int stage) execute,
}) async {
  if (!target.valid) throw ArgumentError.value(target);
  final w = target.width, h = target.height;
  int even(int n) => n + n % 2;
  final scale = nativeSize != null
      ? 'scale=${even(nativeSize.width)}:${even(nativeSize.height)},setsar=1'
      : 'scale=$w:$h:force_original_aspect_ratio=decrease:force_divisible_by=2:reset_sar=1';
  final codec = budget.outputCodec;
  final hevc = codec == VideoCodec.hevc;
  final mpeg4 = codec == VideoCodec.mpeg4;
  var rate = budget.videoKbps;
  Future<bool> pass(int stage, File dest) async {
    final analysis = stage == 1;
    return execute([
      '-hide_banner',
      '-nostdin',
      '-n',
      '-i',
      await open(),
      '-map',
      '0:V:0',
      '-vf',
      '$scale,pad=$w:$h:(ow-iw)/2:(oh-ih)/2:black,setsar=1',
      '-c:v',
      codec.encoder,
      if (!mpeg4) ...['-preset', 'medium'],
      if (hevc && math.min(w, h) < 64) ...['-x265-params', 'ctu=16'],
      '-b:v',
      '${rate}k',
      '-pix_fmt',
      budget.tenBit && !mpeg4 ? 'yuv420p10le' : 'yuv420p',
      '-fps_mode',
      'passthrough',
      '-pass',
      analysis ? '1' : '2',
      // libx265 has its own stats option. Using a standalone path also
      // avoids parsing drive letters and backslashes as x265 parameter syntax.
      hevc ? '-x265-stats' : '-passlogfile',
      '${output.path}.stats',
      if (analysis) ...[
        '-an',
        '-f',
        'null',
        '-',
      ] else ...[
        if (budget.audioCodec != null) ...[
          '-map',
          '0:a:0?',
          if (budget.copyAudio) ...[
            '-c:a',
            'copy',
          ] else ...[
            '-c:a',
            'aac',
            '-b:a',
            '${budget.soundBps}',
            '-ac',
            '2',
          ],
        ],
        if (hevc) ...['-tag:v', 'hvc1'],
        '-movflags',
        '+faststart',
        dest.path,
      ],
    ], stage);
  }

  if (!await pass(1, output) || !await pass(2, output)) return false;
  final size = await output.length();
  final revised = budget.adjustedRate(rate, size);
  if (revised < rate && size > budget.bytes * 1.005) {
    rate = revised;
    final retry = File('${output.path}.retry.mp4');
    if (!await pass(3, retry)) return false;
    if (await retry.length() < size) {
      await output.delete();
      await retry.rename(output.path);
    } else {
      await retry.delete();
    }
  }
  return true;
}

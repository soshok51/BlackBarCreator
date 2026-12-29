import 'dart:io';

import 'package:black_bar_creator/compress.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Match FFprobe video codecs independently of extension and audio', () {
    for (final codec in VideoCodec.values) {
      expect(Budget(12345, 1, sourceCodec: codec.id).outputCodec, codec);
    }
    expect(VideoCodec.fromProbe('hvc1'), VideoCodec.hevc);
    expect(VideoCodec.fromProbe('H265'), VideoCodec.hevc);
    const unsupported = Budget(12345, 1, sourceCodec: 'vp9');
    expect(unsupported.matchingCodec, isNull);
    expect(unsupported.outputCodec, VideoCodec.avc);
  });
  test('Audio and MP4 overhead reduce video budget', () {
    const silent = Budget(10000000, 60);
    const audio = Budget(10000000, 60, audioCodec: 'aac', audioBps: 128000);
    expect(silent.videoKbps - audio.videoKbps, inInclusiveRange(126, 128));
    expect(
      audio.adjustedRate(audio.videoKbps, 11000000),
      lessThan(audio.videoKbps),
    );
    expect(audio.adjustedRate(audio.videoKbps, 9900000), audio.videoKbps);
    expect(audio.copyAudio, isTrue);
    expect(const Budget(5000000, 30, audioCodec: 'opus').copyAudio, isFalse);
  });
  test(
    'Overshoot is corrected from the original, using the same pass log',
    () async {
      final folder = await Directory.systemTemp.createTemp('blackbar-budget-');
      addTearDown(() => folder.delete(recursive: true));
      final output = File('${folder.path}/video.mp4');
      final stages = <int>[];
      final rates = <int>[];
      expect(
        await compress(
          open: () async => 'original.mp4',
          output: output,
          target: (width: 720, height: 1280),
          nativeSize: null,
          budget: const Budget(100000, 1),
          execute: (args, stage) async {
            stages.add(stage);
            expect(args[args.indexOf('-i') + 1], 'original.mp4');
            rates.add(
              int.parse(args[args.indexOf('-b:v') + 1].replaceAll('k', '')),
            );
            if (stage > 1) {
              await File(args.last)
                  .writeAsBytes(List.filled(stage == 2 ? 112000 : 98900, 0));
            }
            return true;
          },
        ),
        isTrue,
      );
      expect(stages, [1, 2, 3]);
      expect(rates.last, lessThan(rates.first));
      expect(await output.length(), 98900);
    },
  );
}

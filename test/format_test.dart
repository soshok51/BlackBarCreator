import 'package:black_bar_creator/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Common sizes and invalid custom frames', () {
    expect(Preset.vertical.at(1080), (width: 1080, height: 1920));
    expect(Preset.landscape.at(720), (width: 1280, height: 720));
    expect(Preset.portrait.at(1080), (width: 1080, height: 1350));
    expect((width: 777, height: 1024).valid, isFalse);
    expect((width: 8192, height: 8192).valid, isFalse);
    expect((width: 0, height: 960).valid, isFalse);
  });
  test('Padding never cuts a pixel and produces the requested ratio', () {
    for (final preset in Preset.values) {
      for (final input in [
        (width: 1920, height: 1080),
        (width: 901, height: 811),
        (width: 720, height: 1280),
      ]) {
        final output = preset.expand(input);
        expect(output.aspect, closeTo(preset.x / preset.y, 1e-8));
        expect(output.width, greaterThanOrEqualTo(input.width));
        expect(output.height, greaterThanOrEqualTo(input.height));
        expect(output.valid, isTrue);
      }
    }
  });
  test('Display size handles rotation and non-square pixels', () {
    expect(displaySize(720, 576, '16:15', -90), (width: 576, height: 768));
    expect(displaySize(1920, 1080, '0:1', 180), (width: 1920, height: 1080));
  });
}

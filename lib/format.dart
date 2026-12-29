import 'dart:math' as math;

typedef Pixels = ({int width, int height});

extension CanvasSize on Pixels {
  double get aspect => width / height;
  String get label => '$width × $height';
  bool get valid =>
      width >= 16 &&
      height >= 16 &&
      width.isEven &&
      height.isEven &&
      width <= 8192 &&
      height <= 8192 &&
      width * height <= 33554432;
}

enum Preset {
  vertical(9, 16),
  landscape(16, 9),
  square(1, 1),
  portrait(4, 5),
  classic(4, 3),
  tall(3, 4),
  cinema(21, 9);

  const Preset(this.x, this.y);
  final int x, y;
  String get label => '$x:$y';

  Pixels at(int shortEdge) {
    final unit = shortEdge / math.min(x, y);
    return (
      width: (x * unit / 2).round() * 2,
      height: (y * unit / 2).round() * 2,
    );
  }

  // Keep the entire square-pixel picture at native scale. Both dimensions
  // must be even for yuv420p. Reduce 21:9 before rounding the multiplier.
  Pixels expand(Pixels source) {
    final divisor = x.gcd(y);
    final a = x ~/ divisor, b = y ~/ divisor;
    final k = (math.max(source.width / a, source.height / b) / 2).ceil() * 2;
    return (width: a * k, height: b * k);
  }
}

Pixels displaySize(int width, int height, String? sar, int rotation) {
  final parts = sar?.split(':');
  if (parts != null && parts.length == 2) {
    final n = int.tryParse(parts.first) ?? 0;
    final d = int.tryParse(parts.last) ?? 0;
    if (n > 0 && d > 0) width = (width * n / d).round();
  }
  return rotation.abs() % 180 == 90
      ? (width: height, height: width)
      : (width: width, height: height);
}

enum Quality {
  high('Высокое', 18),
  normal('Обычное', 21),
  small('Компактное', 26);

  const Quality(this.label, this.crf);
  final String label;
  final int crf;
}

List<String> encodeArgs(
  String source,
  String output,
  Pixels target, {
  required Pixels? nativeSize,
  required Quality quality,
}) {
  if (!target.valid) throw ArgumentError.value(target);
  final w = target.width, h = target.height;
  int even(int n) => n + n % 2;
  final scale = nativeSize != null
      ? 'scale=${even(nativeSize.width)}:${even(nativeSize.height)},setsar=1'
      : 'scale=$w:$h:force_original_aspect_ratio=decrease:force_divisible_by=2:reset_sar=1';
  return [
    '-hide_banner',
    '-nostdin',
    '-n',
    '-i',
    source,
    '-map',
    '0:V:0',
    '-map',
    '0:a:0?',
    '-vf',
    '$scale,format=yuv444p,pad=$w:$h:(ow-iw)/2:(oh-ih)/2:black,setsar=1',
    '-c:v',
    'libx264',
    '-preset',
    'veryfast',
    '-crf',
    '${quality.crf}',
    '-pix_fmt',
    'yuv420p',
    '-c:a',
    'aac',
    '-b:a',
    '192k',
    '-movflags',
    '+faststart',
    output,
  ];
}

// tool/generate_icon.dart
// Run with: dart run tool/generate_icon.dart
//
// Generates a 1024x1024 app icon PNG — variant D "Bold Simple":
//   Single dark background with blue-left / red-right radial glow
//   One large centered "7" with blue→red horizontal gradient stroke
//   Smooth SDF-rendered stroke with rounded caps and anti-aliased edges
//
// Uses the `image` package (pure Dart, no Flutter engine needed).

// ignore_for_file: avoid_print

import 'dart:io';
import 'dart:math' as math;
import 'package:image/image.dart' as img;

void main() {
  const int size = 1024;
  final image = img.Image(width: size, height: size);

  // ── Background — flat dark ────────────────────────────────────────────────
  img.fill(image, color: img.ColorRgba8(14, 12, 22, 255));

  // ── Dual radial glow (blue-left, red-right) ───────────────────────────────
  final cx = size ~/ 2, cy = size ~/ 2;
  for (int y = 0; y < size; y++) {
    for (int x = 0; x < size; x++) {
      final dx = (x - cx).toDouble(), dy = (y - cy).toDouble();
      final dist = math.sqrt(dx * dx + dy * dy);
      final fade = math.exp(-dist / (size * 0.55));
      if (fade < 0.005) continue;
      final hpos = x / size.toDouble() - 0.5;
      final blueS = ((-hpos + 0.15).clamp(0.0, 0.5) * 2).clamp(0.0, 1.0);
      final redS  = ((hpos  + 0.15).clamp(0.0, 0.5) * 2).clamp(0.0, 1.0);
      final a = (fade * 200).round().clamp(0, 255);
      if (blueS > 0.02) _blend(image, x, y, img.ColorRgba8(20, 60, 180, (a * blueS).round().clamp(0, 255)));
      if (redS  > 0.02) _blend(image, x, y, img.ColorRgba8(200, 40, 0,  (a * redS ).round().clamp(0, 255)));
    }
  }

  // ── SDF "7" — glow layers then filled stroke ──────────────────────────────
  // Geometry spans y=-280..+340 (center=+30 units), shift cy up to visually center
  const double sc = 0.74;
  final ppu = sc * size / 1000.0;
  final cy7 = size ~/ 2 - (30 * ppu).round();

  for (final layer in [(30.0, 50), (20.0, 80), (10.0, 120)]) {
    _sdfDraw7GlowBicolor(image, size, cx: cx, cy: cy7, scale: sc,
        glowRadius: layer.$1, alpha: layer.$2);
  }
  _sdfDraw7FillHorizontal(image, size, cx: cx, cy: cy7, scale: sc,
      leftColor:  img.ColorRgba8(80, 160, 255, 255),
      rightColor: img.ColorRgba8(220, 40, 0, 255));

  // ── Rounded corners mask ──────────────────────────────────────────────────
  _applyRoundedCorners(image, size, radius: (size * 0.175).round());

  // ── Write PNG ─────────────────────────────────────────────────────────────
  final outFile = File('assets/icon/app_icon.png');
  outFile.writeAsBytesSync(img.encodePng(image));
  print('Icon written to ${outFile.path} (${outFile.lengthSync()} bytes)');
}

// ── SDF "7" definition ────────────────────────────────────────────────────────
//   Segment 1 (top bar):  (-300,-280) → (260,-280)  half-width=110
//   Segment 2 (diagonal): (260,-280)  → (-60,340)   half-width=110
// Coordinates in normalized space: 1000 units = full icon height.

double _sdf7(double nx, double ny, {double strokeHW = 110.0}) {
  double segDist(double px, double py,
                 double ax, double ay, double bx, double by) {
    final abx = bx - ax, aby = by - ay;
    final len2 = abx * abx + aby * aby;
    if (len2 == 0) return math.sqrt((px-ax)*(px-ax) + (py-ay)*(py-ay));
    final t = ((px-ax)*abx + (py-ay)*aby) / len2;
    final tc = t.clamp(0.0, 1.0);
    final qx = ax + tc * abx, qy = ay + tc * aby;
    return math.sqrt((px-qx)*(px-qx) + (py-qy)*(py-qy));
  }
  final d1 = segDist(nx, ny, -300, -280,  260, -280); // top bar
  final d2 = segDist(nx, ny,  260, -280,  -60,  340); // diagonal
  return math.min(d1, d2) - strokeHW;
}

// ── SDF fill with horizontal blue→red gradient ────────────────────────────────

void _sdfDraw7FillHorizontal(img.Image im, int s, {
  required int cx, required int cy, required double scale,
  required img.ColorRgba8 leftColor, required img.ColorRgba8 rightColor,
}) {
  final ppu = scale * s / 1000.0;
  final pad = (120 * ppu).ceil();
  final xMin = (cx + (-300) * ppu).floor() - pad;
  final xMax = (cx + ( 260) * ppu).ceil()  + pad;
  final yMin = (cy + (-280) * ppu).floor() - pad;
  final yMax = (cy + ( 340) * ppu).ceil()  + pad;
  for (int y = yMin; y <= yMax; y++) for (int x = xMin; x <= xMax; x++) {
    if (x < 0 || x >= im.width || y < 0 || y >= im.height) continue;
    final nx = (x - cx) / ppu;
    final ny = (y - cy) / ppu;
    final d = _sdf7(nx, ny);
    if (d > 2.0) continue;
    final feather = 1.5 / ppu;
    final alpha = (1.0 - (d / feather).clamp(-1.0, 1.0)) * 0.5 + 0.5;
    if (alpha <= 0) continue;
    final t = ((nx + 300) / 560.0).clamp(0.0, 1.0);
    final r = _li(leftColor.r.toInt(), rightColor.r.toInt(), t);
    final g = _li(leftColor.g.toInt(), rightColor.g.toInt(), t);
    final b = _li(leftColor.b.toInt(), rightColor.b.toInt(), t);
    _blend(im, x, y, img.ColorRgba8(r, g, b, (alpha * 255).round().clamp(0, 255)));
  }
}

// ── SDF bicolor glow ──────────────────────────────────────────────────────────

void _sdfDraw7GlowBicolor(img.Image im, int s, {
  required int cx, required int cy, required double scale,
  required double glowRadius, required int alpha,
}) {
  final ppu = scale * s / 1000.0;
  final pad = (120 * ppu).ceil() + (glowRadius * 2).ceil();
  final xMin = (cx + (-300) * ppu).floor() - pad;
  final xMax = (cx + ( 260) * ppu).ceil()  + pad;
  final yMin = (cy + (-280) * ppu).floor() - pad;
  final yMax = (cy + ( 340) * ppu).ceil()  + pad;
  for (int y = yMin; y <= yMax; y++) for (int x = xMin; x <= xMax; x++) {
    if (x < 0 || x >= im.width || y < 0 || y >= im.height) continue;
    final nx = (x - cx) / ppu;
    final ny = (y - cy) / ppu;
    final d = _sdf7(nx, ny);
    final dPx = d * ppu;
    if (dPx < 0 || dPx > glowRadius * 2) continue;
    final fade = math.exp(-dPx / glowRadius);
    final a2 = (fade * alpha).round().clamp(0, 255);
    if (a2 < 2) continue;
    final hpos = (x - cx) / (s * scale);
    final blueS = (-hpos + 0.1).clamp(0.0, 0.5) * 2;
    final redS  = ( hpos + 0.1).clamp(0.0, 0.5) * 2;
    if (blueS > 0.02) _blend(im, x, y, img.ColorRgba8(30, 80, 220, (a2 * blueS).round().clamp(0, 255)));
    if (redS  > 0.02) _blend(im, x, y, img.ColorRgba8(220, 50, 0,  (a2 * redS ).round().clamp(0, 255)));
  }
}

// ── Rounded corners mask ──────────────────────────────────────────────────────

void _applyRoundedCorners(img.Image im, int s, {required int radius}) {
  for (int y = 0; y < s; y++) for (int x = 0; x < s; x++) {
    int cx2 = -1, cy2 = -1;
    if (x < radius && y < radius)           { cx2 = radius;   cy2 = radius; }
    else if (x >= s-radius && y < radius)   { cx2 = s-radius; cy2 = radius; }
    else if (x < radius && y >= s-radius)   { cx2 = radius;   cy2 = s-radius; }
    else if (x >= s-radius && y >= s-radius){ cx2 = s-radius; cy2 = s-radius; }
    if (cx2 >= 0) {
      final dx = x - cx2, dy = y - cy2;
      if (dx * dx + dy * dy > radius * radius)
        im.setPixel(x, y, img.ColorRgba8(0, 0, 0, 0));
    }
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

int _li(num a, num b, double t) => (a + (b - a) * t).round().clamp(0, 255);

void _blend(img.Image im, int x, int y, img.ColorRgba8 src) {
  if (x < 0 || x >= im.width || y < 0 || y >= im.height) return;
  final sa = src.a.toInt();
  if (sa == 0) return;
  if (sa == 255) { im.setPixel(x, y, src); return; }
  final dst = im.getPixel(x, y);
  final da = 255 - sa;
  im.setPixel(x, y, img.ColorRgba8(
    (src.r.toInt() * sa ~/ 255 + dst.r.toInt() * da ~/ 255).clamp(0, 255),
    (src.g.toInt() * sa ~/ 255 + dst.g.toInt() * da ~/ 255).clamp(0, 255),
    (src.b.toInt() * sa ~/ 255 + dst.b.toInt() * da ~/ 255).clamp(0, 255),
    255));
}

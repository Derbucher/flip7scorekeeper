// tool/preview_icons.dart
// Run with: dart run tool/preview_icons.dart
//
// Generates assets/icon/preview.png — a 1800×620 image with four 400×400
// icon variants side by side so you can compare them before committing.
//
// Variants:
//   A — Current       (replication of the existing generate_icon.dart logic)
//   B — SDF Clean     (stroke-SDF renderer, layered glow, card-like bg)
//   C — Card Face     (literal playing-card aesthetic, white + dark card)
//   D — Bold Simple   (single large 7, blue→red gradient, no split)

// ignore_for_file: avoid_print

import 'dart:io';
import 'dart:math' as math;
import 'package:image/image.dart' as img;

// ── Entry point ───────────────────────────────────────────────────────────────

void main() {
  const int iconSize = 400;
  const int pad      = 50;
  const int labelH   = 60;
  const int cols     = 4;
  const int W = pad * (cols + 1) + iconSize * cols;   // 1650
  const int H = pad * 2 + iconSize + labelH;           // 560

  final canvas = img.Image(width: W, height: H);
  // Neutral dark background
  img.fill(canvas, color: img.ColorRgba8(30, 30, 38, 255));

  // Column x-positions
  final xs = List.generate(cols, (i) => pad + i * (iconSize + pad));
  final iconY = pad;
  // Render each variant into its own sub-image then composite
  final variants = <void Function(img.Image, int)>[
    _renderA, _renderB, _renderC, _renderD,
  ];
  final labels = ['A  Current', 'B  SDF Clean', 'C  Card Face', 'D  Bold Simple'];

  for (int i = 0; i < cols; i++) {
    final sub = img.Image(width: iconSize, height: iconSize);
    img.fill(sub, color: img.ColorRgba8(0, 0, 0, 0));
    variants[i](sub, iconSize);
    _composite(canvas, sub, xs[i], iconY);
    _drawLabel(canvas, xs[i], iconY + iconSize + 10, iconSize, labels[i]);
  }

  final outFile = File('assets/icon/preview.png');
  outFile.writeAsBytesSync(img.encodePng(canvas));
  print('Preview written to ${outFile.path}');
}

// ═══════════════════════════════════════════════════════════════════════════════
// VARIANT A — Current (replication of generate_icon.dart)
// ═══════════════════════════════════════════════════════════════════════════════

void _renderA(img.Image im, int s) {
  _aFillLeft(im, s);
  _aFillRight(im, s);
  _aDrawEmbers(im, s);
  _aDrawFlames(im, s);
  // Blue 7
  _aDrawBold7(im, s, cx: (s * 0.265).round(), cy: (s * 0.505).round(),
      scale: 0.38, fill: img.ColorRgba8(19, 80, 160, 255), glow: null);
  // Red 7 glow then fill
  _aDrawBold7Glow(im, s, cx: (s * 0.74).round(), cy: (s * 0.52).round(), scale: 0.38);
  _aDrawBold7(im, s, cx: (s * 0.74).round(), cy: (s * 0.52).round(),
      scale: 0.38, fill: img.ColorRgba8(200, 16, 0, 255), glow: img.ColorRgba8(255, 100, 0, 255));
  _aDivider(im, s);
  _roundCorners(im, s, r: (s * 0.175).round());
}

void _aFillLeft(img.Image im, int s) {
  final half = s ~/ 2;
  for (int y = 0; y < s; y++) for (int x = 0; x < half; x++) {
    final t = (x / half + y / s) / 2.0;
    im.setPixel(x, y, img.ColorRgba8(_li(255,220,t), _li(255,230,t), _li(255,245,t), 255));
  }
  for (int y = 0; y < s; y++) for (int x = half - 14; x < half; x++) {
    final t = (x - (half - 14)) / 14.0;
    final a = ((1 - t) * 55).round();
    final px = im.getPixel(x, y);
    im.setPixel(x, y, img.ColorRgba8(
      (px.r * (255 - a) ~/ 255).clamp(0,255),
      (px.g * (255 - a) ~/ 255).clamp(0,255),
      (px.b * (255 - a) ~/ 255).clamp(0,255), 255));
  }
}

void _aFillRight(img.Image im, int s) {
  final half = s ~/ 2;
  final gcx = s * 0.73, gcy = s * 0.55;
  for (int y = 0; y < s; y++) for (int x = half; x < s; x++) {
    final d = math.sqrt(math.pow(x-gcx,2)+math.pow(y-gcy,2));
    final t = (d / (s * 0.65)).clamp(0.0, 1.0);
    im.setPixel(x, y, img.ColorRgba8(_li(80,13,t), _li(4,0,t), _li(4,0,t), 255));
  }
}

void _aDrawEmbers(img.Image im, int s) {
  final rng = math.Random(42); final half = s ~/ 2;
  final ec = [img.ColorRgba8(255,102,0,0),img.ColorRgba8(255,68,0,0),
              img.ColorRgba8(255,170,0,0),img.ColorRgba8(255,136,0,0)];
  for (int i = 0; i < 60; i++) {
    final x = (half + rng.nextDouble()*half*0.92).round();
    final y = (s*0.12 + rng.nextDouble()*s*0.78).round();
    final r = (2.5 + rng.nextDouble()*5.0).round();
    final a = 80 + rng.nextInt(140);
    final c = ec[rng.nextInt(ec.length)];
    _circBlend(im, x, y, r, img.ColorRgba8(c.r.toInt(), c.g.toInt(), c.b.toInt(), a));
  }
}

void _aDrawFlames(img.Image im, int s) {
  final bcx = (s*0.735).round(), bY = (s*0.295).round(), h = (s*0.28).round();
  final fl = [(-31,21,1.00,img.ColorRgba8(255,140,0,200)),(-12,17,1.25,img.ColorRgba8(255,96,0,210)),
              (0,23,1.50,img.ColorRgba8(255,69,0,220)),(16,19,1.15,img.ColorRgba8(255,106,0,200)),
              (35,16,0.90,img.ColorRgba8(255,128,0,190)),(-43,15,0.75,img.ColorRgba8(255,170,0,180)),
              (47,14,0.70,img.ColorRgba8(255,144,0,175))];
  for (final f in fl) _aFlame(im, cx: bcx+f.$1, baseY: bY, w: f.$2, h: (h*f.$3).round(), col: f.$4);
}

void _aFlame(img.Image im, {required int cx, required int baseY, required int w, required int h, required img.ColorRgba8 col}) {
  final rng = math.Random(cx*31+baseY);
  final wb = ((rng.nextDouble()-0.5)*w*0.4).round();
  for (int y = baseY-h; y <= baseY; y++) {
    final t = (baseY-y)/h.toDouble();
    final hw = (w/2.0*(1.0-t*0.7)).round();
    final cx2 = cx + (wb*t).round();
    for (int x = cx2-hw; x <= cx2+hw; x++) {
      if (x<0||x>=im.width||y<0||y>=im.height) continue;
      final a = ((1.0-t*t)*col.a).round().clamp(0,255);
      final df = (x-cx2).abs()/(hw+1.0);
      final br = (1.0-df).clamp(0.0,1.0);
      _blend(im, x, y, img.ColorRgba8(
        _lf(col.r.toInt(),255,br*0.4).round().clamp(0,255),
        _lf(col.g.toInt(),220,br*0.3).round().clamp(0,255),
        col.b.toInt(), a));
    }
  }
}

bool _a7pt(double nx, double ny) {
  if (nx>=-340&&nx<=340&&ny>=-360&&ny<=-220) return true;
  if (ny<-220||ny>400) return false;
  final c = 620*nx+280*ny;
  return c>=62400&&c<=149200;
}

void _aDrawBold7(img.Image im, int s, {required int cx, required int cy, required double scale,
    required img.ColorRgba8 fill, img.ColorRgba8? glow}) {
  final hs = (s*scale*0.5).round();
  for (int y=cy-hs; y<=cy+hs; y++) for (int x=cx-hs; x<=cx+hs; x++) {
    if (x<0||x>=im.width||y<0||y>=im.height) continue;
    final nx=(x-cx)/(scale*500.0)*1000.0, ny=(y-cy)/(scale*500.0)*1000.0;
    if (_a7pt(nx,ny)) {
      if (glow!=null) {
        final t=((ny+360)/760.0).clamp(0.0,1.0);
        _blend(im,x,y,img.ColorRgba8(_li(glow.r.toInt(),fill.r.toInt(),t),
          _li(glow.g.toInt(),fill.g.toInt(),t),_li(glow.b.toInt(),fill.b.toInt(),t),255));
      } else { im.setPixel(x,y,fill); }
    }
  }
}

void _aDrawBold7Glow(img.Image im, int s, {required int cx, required int cy, required double scale}) {
  final layers=[(11,img.ColorRgba8(255,170,0,60)),(7,img.ColorRgba8(255,102,0,90)),
                (4,img.ColorRgba8(255,51,0,130)),(2,img.ColorRgba8(255,30,0,180))];
  for (final l in layers) {
    final exp=l.$1; final col=l.$2;
    final hs=(s*scale*0.5).round()+exp+4;
    for (int y=cy-hs; y<=cy+hs; y++) for (int x=cx-hs; x<=cx+hs; x++) {
      if (x<0||x>=im.width||y<0||y>=im.height) continue;
      bool inG=false;
      outer: for (int dy=-exp; dy<=exp; dy++) for (int dx=-exp; dx<=exp; dx++) {
        if (dx*dx+dy*dy>exp*exp) continue;
        if (_a7pt((x+dx-cx)/(scale*500.0)*1000.0,(y+dy-cy)/(scale*500.0)*1000.0)) { inG=true; break outer; }
      }
      if (inG) _blend(im,x,y,col);
    }
  }
}

void _aDivider(img.Image im, int s) {
  final cx=s~/2;
  for (int y=0; y<s; y++) for (int x=cx; x<cx+7; x++) {
    if (x>=im.width) break;
    final t=(x-cx)/7.0; final a=((1-t)*90).round();
    _blend(im, x, y, img.ColorRgba8(0,0,0,a));
  }
  for (int y=0; y<s; y++) for (int dx=-3; dx<3; dx++) {
    final x=cx+dx; if (x<0||x>=im.width) continue;
    final t=(dx+3)/6.0;
    int v; if(t<0.35) v=_li(136,221,t/0.35); else if(t<0.65) v=_li(221,170,(t-0.35)/0.30); else v=_li(170,102,(t-0.65)/0.35);
    im.setPixel(x, y, img.ColorRgba8(v,v,v,255));
  }
  final hx=cx, hy=s~/2;
  _circBlend(im,hx,hy,9,img.ColorRgba8(0,0,0,100));
  for (int dy=-8; dy<=8; dy++) for (int dx=-8; dx<=8; dx++) {
    if (dx*dx+dy*dy>64) continue;
    final d=math.sqrt((dx*dx+dy*dy).toDouble()), t=d/8.0;
    im.setPixel(hx+dx,hy+dy,img.ColorRgba8(_li(238,85,t),_li(238,85,t),_li(238,85,t),255));
  }
  _circFill(im,hx,hy,2,img.ColorRgba8(51,51,51,255));
}

// ═══════════════════════════════════════════════════════════════════════════════
// VARIANT B — SDF Clean
// ═══════════════════════════════════════════════════════════════════════════════

void _renderB(img.Image im, int s) {
  _bFillLeft(im, s);
  _bFillRight(im, s);
  _bDrawEmbers(im, s);
  _bDrawFlames(im, s);
  // Blue 7: glow then fill
  _sdfDraw7Glow(im, s, cx: (s*0.265).round(), cy: (s*0.50).round(), scale: 0.44,
    glowColor: img.ColorRgba8(80,140,255,255), glowRadius: 22.0);
  _sdfDraw7Fill(im, s, cx: (s*0.265).round(), cy: (s*0.50).round(), scale: 0.44,
    topColor: img.ColorRgba8(60,160,255,255), botColor: img.ColorRgba8(15,70,200,255));
  // Red 7: glow then fill
  _sdfDraw7Glow(im, s, cx: (s*0.735).round(), cy: (s*0.52).round(), scale: 0.44,
    glowColor: img.ColorRgba8(255,120,0,255), glowRadius: 28.0);
  _sdfDraw7Fill(im, s, cx: (s*0.735).round(), cy: (s*0.52).round(), scale: 0.44,
    topColor: img.ColorRgba8(255,100,0,255), botColor: img.ColorRgba8(180,10,0,255));
  _bDivider(im, s);
  _roundCorners(im, s, r: (s*0.175).round());
}

void _bFillLeft(img.Image im, int s) {
  final half = s ~/ 2;
  for (int y = 0; y < s; y++) for (int x = 0; x < half; x++) {
    // Rich white-to-blue card face
    final tx = x / half.toDouble();
    final ty = y / s.toDouble();
    final t = tx * 0.3 + ty * 0.15;
    im.setPixel(x, y, img.ColorRgba8(_li(255,210,t), _li(255,225,t), _li(255,250,t), 255));
  }
  // Blue accent band along the top
  for (int y = 0; y < (s*0.045).round(); y++) for (int x = 0; x < half; x++) {
    final bandT = y / (s*0.045);
    im.setPixel(x, y, img.ColorRgba8(_li(20,255,bandT), _li(80,225,bandT), _li(200,250,bandT), 255));
  }
  // Subtle vignette on right edge
  for (int y = 0; y < s; y++) for (int x = (half-20); x < half; x++) {
    final t = (x-(half-20))/20.0;
    _blend(im,x,y,img.ColorRgba8(0,0,0,((1-t)*40).round()));
  }
}

void _bFillRight(img.Image im, int s) {
  final half = s ~/ 2;
  // Layered concentric radial glows
  final gcx = s * 0.735, gcy = s * 0.52;
  for (int y = 0; y < s; y++) for (int x = half; x < s; x++) {
    final d = math.sqrt(math.pow(x-gcx,2)+math.pow(y-gcy,2)) / s;
    int r, g, b;
    if (d < 0.18) {
      final t = d / 0.18;
      r=_li(90,60,t); g=_li(15,5,t); b=_li(5,2,t);
    } else if (d < 0.35) {
      final t = (d-0.18)/0.17;
      r=_li(60,35,t); g=_li(5,2,t); b=_li(2,0,t);
    } else if (d < 0.55) {
      final t = (d-0.35)/0.20;
      r=_li(35,18,t); g=_li(2,0,t); b=0;
    } else {
      final t = ((d-0.55)/0.20).clamp(0.0,1.0);
      r=_li(18,8,t); g=0; b=0;
    }
    im.setPixel(x, y, img.ColorRgba8(r.clamp(0,255),g.clamp(0,255),b.clamp(0,255),255));
  }
}

void _bDrawEmbers(img.Image im, int s) {
  final rng = math.Random(7); final half = s ~/ 2;
  for (int i = 0; i < 70; i++) {
    final x = (half + rng.nextDouble()*half*0.90).round();
    final y = (s*0.10 + rng.nextDouble()*s*0.80).round();
    final r = (1.5 + rng.nextDouble()*4.0).round().clamp(1,4);
    final a = 60 + rng.nextInt(160);
    final hue = rng.nextDouble();
    final er = 255, eg = (hue < 0.5 ? _lf(200,80,hue*2) : 80).round();
    _circBlend(im, x, y, r, img.ColorRgba8(er, eg.clamp(0,255), 0, a));
  }
}

void _bDrawFlames(img.Image im, int s) {
  final bcx=(s*0.735).round(), bY=(s*0.28).round(), h=(s*0.22).round();
  final fl=[(-28,20,1.00,img.ColorRgba8(255,140,0,160)),(-10,16,1.30,img.ColorRgba8(255,80,0,180)),
            (0,22,1.60,img.ColorRgba8(255,55,0,190)),(15,18,1.20,img.ColorRgba8(255,100,0,160)),
            (32,14,0.85,img.ColorRgba8(255,120,0,150)),(-40,13,0.70,img.ColorRgba8(255,160,0,140)),
            (44,12,0.65,img.ColorRgba8(255,130,0,140))];
  for (final f in fl) _aFlame(im, cx: bcx+f.$1, baseY: bY, w: f.$2, h: (h*f.$3).round(), col: f.$4);
}

void _bDivider(img.Image im, int s) {
  final cx=s~/2;
  for (int y=0; y<s; y++) for (int x=cx; x<cx+10; x++) {
    if (x>=im.width) break;
    final t=(x-cx)/10.0;
    _blend(im,x,y,img.ColorRgba8(0,0,0,((1-t)*80).round()));
  }
  for (int y=0; y<s; y++) for (int dx=-4; dx<4; dx++) {
    final x=cx+dx; if(x<0||x>=im.width) continue;
    final t=(dx+4)/8.0;
    int v; if(t<0.3) v=_li(120,230,t/0.3); else if(t<0.6) v=_li(230,180,(t-0.3)/0.3); else v=_li(180,100,(t-0.6)/0.4);
    im.setPixel(x,y,img.ColorRgba8(v,v,v,255));
  }
  // 3 bolts: top-third, center, bottom-third
  for (final hy in [s~/3, s~/2, (s*2~/3)]) {
    final bR = hy == s~/2 ? 9 : 6;
    _circBlend(im,cx,hy,bR+3,img.ColorRgba8(0,0,0,100));
    for (int dy=-bR; dy<=bR; dy++) for (int dx=-bR; dx<=bR; dx++) {
      if (dx*dx+dy*dy>bR*bR) continue;
      final d=math.sqrt((dx*dx+dy*dy).toDouble()), t=d/bR;
      im.setPixel(cx+dx,hy+dy,img.ColorRgba8(_li(240,80,t),_li(240,80,t),_li(240,80,t),255));
    }
    _circFill(im,cx,hy,bR~/3,img.ColorRgba8(40,40,40,255));
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// VARIANT C — Card Face
// ═══════════════════════════════════════════════════════════════════════════════

void _renderC(img.Image im, int s) {
  // Full dark background
  img.fill(im, color: img.ColorRgba8(18,18,28,255));

  // Left card (white)
  _cDrawCard(im, s,
    cardX: (s*0.04).round(), cardY: (s*0.06).round(),
    cardW: (s*0.44).round(), cardH: (s*0.88).round(),
    bgTop: img.ColorRgba8(255,255,255,255), bgBot: img.ColorRgba8(230,235,248,255),
    borderColor: img.ColorRgba8(20,90,200,255),
    sevenTop: img.ColorRgba8(15,75,200,255), sevenBot: img.ColorRgba8(10,50,160,255),
  );

  // Right card (dark)
  _cDrawCard(im, s,
    cardX: (s*0.52).round(), cardY: (s*0.06).round(),
    cardW: (s*0.44).round(), cardH: (s*0.88).round(),
    bgTop: img.ColorRgba8(30,5,5,255), bgBot: img.ColorRgba8(18,2,2,255),
    borderColor: img.ColorRgba8(180,20,0,255),
    sevenTop: img.ColorRgba8(255,90,0,255), sevenBot: img.ColorRgba8(180,10,0,255),
  );

  _roundCorners(im, s, r: (s*0.175).round());
}

void _cDrawCard(img.Image im, int s, {
  required int cardX, required int cardY, required int cardW, required int cardH,
  required img.ColorRgba8 bgTop, required img.ColorRgba8 bgBot,
  required img.ColorRgba8 borderColor, required img.ColorRgba8 sevenTop, required img.ColorRgba8 sevenBot,
}) {
  final cr = (cardW * 0.12).round(); // card corner radius

  // Drop shadow
  for (int dy = 4; dy <= 10; dy++) {
    final sa = (130 * (1-(dy-4)/8.0)).round();
    for (int y = cardY+dy; y < cardY+cardH+dy; y++) for (int x = cardX+4; x < cardX+cardW+4; x++) {
      if (x<0||x>=im.width||y<0||y>=im.height) continue;
      _blend(im, x, y, img.ColorRgba8(0,0,0,sa~/dy.clamp(1,10)));
    }
  }

  // Card fill with rounded corners
  for (int y = cardY; y < cardY+cardH; y++) for (int x = cardX; x < cardX+cardW; x++) {
    if (x<0||x>=im.width||y<0||y>=im.height) continue;
    // Check rounded corners
    int cx2=-1, cy2=-1;
    if (x<cardX+cr&&y<cardY+cr) { cx2=cardX+cr; cy2=cardY+cr; }
    else if (x>=cardX+cardW-cr&&y<cardY+cr) { cx2=cardX+cardW-cr; cy2=cardY+cr; }
    else if (x<cardX+cr&&y>=cardY+cardH-cr) { cx2=cardX+cr; cy2=cardY+cardH-cr; }
    else if (x>=cardX+cardW-cr&&y>=cardY+cardH-cr) { cx2=cardX+cardW-cr; cy2=cardY+cardH-cr; }
    if (cx2>=0) {
      final ddx=x-cx2, ddy=y-cy2;
      if (ddx*ddx+ddy*ddy>cr*cr) continue;
    }
    final t = (y-cardY)/cardH.toDouble();
    im.setPixel(x, y, img.ColorRgba8(_li(bgTop.r.toInt(),bgBot.r.toInt(),t),
      _li(bgTop.g.toInt(),bgBot.g.toInt(),t), _li(bgTop.b.toInt(),bgBot.b.toInt(),t), 255));
  }

  // Border
  for (int y = cardY; y < cardY+cardH; y++) for (int x = cardX; x < cardX+cardW; x++) {
    if (x<0||x>=im.width||y<0||y>=im.height) continue;
    final onEdge = (x < cardX+3 || x >= cardX+cardW-3 || y < cardY+3 || y >= cardY+cardH-3);
    if (!onEdge) continue;
    // Same corner clip
    int cx2=-1,cy2=-1;
    if (x<cardX+cr&&y<cardY+cr){cx2=cardX+cr;cy2=cardY+cr;}
    else if(x>=cardX+cardW-cr&&y<cardY+cr){cx2=cardX+cardW-cr;cy2=cardY+cr;}
    else if(x<cardX+cr&&y>=cardY+cardH-cr){cx2=cardX+cr;cy2=cardY+cardH-cr;}
    else if(x>=cardX+cardW-cr&&y>=cardY+cardH-cr){cx2=cardX+cardW-cr;cy2=cardY+cardH-cr;}
    if(cx2>=0){final ddx=x-cx2,ddy=y-cy2;if(ddx*ddx+ddy*ddy>cr*cr)continue;}
    _blend(im, x, y, img.ColorRgba8(borderColor.r.toInt(),borderColor.g.toInt(),borderColor.b.toInt(),200));
  }

  // Large centered 7 using SDF
  final cx7 = cardX + cardW ~/ 2;
  final cy7 = cardY + cardH ~/ 2 + (s * 0.02).round();
  final sc7 = cardW / s.toDouble() * 0.82;
  _sdfDraw7Glow(im, s, cx: cx7, cy: cy7, scale: sc7,
    glowColor: img.ColorRgba8(sevenTop.r.toInt(), sevenTop.g.toInt(), sevenTop.b.toInt(), 255),
    glowRadius: 10.0);
  _sdfDraw7Fill(im, s, cx: cx7, cy: cy7, scale: sc7,
    topColor: sevenTop, botColor: sevenBot);
}

// ═══════════════════════════════════════════════════════════════════════════════
// VARIANT D — Bold Simple
// ═══════════════════════════════════════════════════════════════════════════════

void _renderD(img.Image im, int s) {
  // Dark background — flat dark color, no vignette fade to black
  for (int y = 0; y < s; y++) for (int x = 0; x < s; x++) {
    im.setPixel(x, y, img.ColorRgba8(14, 12, 22, 255));
  }

  // Dual radial glow behind the 7 — blue-left, red-right, large radius to fill corners
  final cx = s ~/ 2, cy = s ~/ 2;
  for (int y = 0; y < s; y++) for (int x = 0; x < s; x++) {
    final dx = (x - cx).toDouble(), dy = (y - cy).toDouble();
    final dist = math.sqrt(dx*dx+dy*dy);
    final fade = math.exp(-dist / (s * 0.55));
    if (fade < 0.005) continue;
    // horizontal position determines blue vs red glow
    final hpos = (x / s.toDouble() - 0.5); // -0.5 left, +0.5 right
    final blueStrength = ((-hpos + 0.15).clamp(0.0, 0.5) * 2).clamp(0.0,1.0);
    final redStrength  = ((hpos + 0.15).clamp(0.0, 0.5) * 2).clamp(0.0,1.0);
    final a = (fade * 200).round().clamp(0,255);
    if (blueStrength > 0.02) _blend(im,x,y,img.ColorRgba8(20,60,180,(a*blueStrength).round().clamp(0,255)));
    if (redStrength  > 0.02) _blend(im,x,y,img.ColorRgba8(200,40,0,(a*redStrength).round().clamp(0,255)));
  }

  // Large centered 7 — blue→red horizontal gradient across the stroke
  // Geometry spans y=-280..+340 (center=+30 units), shift cy up to visually center
  final sc = 0.74;
  final ppu = sc * s / 1000.0;
  final cy7 = s ~/ 2 - (30 * ppu).round();
  // Glow layers
  for (final layer in [(30.0, 50),(20.0, 80),(10.0, 120)]) {
    final gr = layer.$1; final ga = layer.$2;
    _sdfDraw7GlowBicolor(im, s, cx: cx, cy: cy7, scale: sc, glowRadius: gr, alpha: ga);
  }
  // Filled 7 with left-right gradient
  _sdfDraw7FillHorizontal(im, s, cx: cx, cy: cy7, scale: sc,
    leftColor: img.ColorRgba8(80,160,255,255), rightColor: img.ColorRgba8(220,40,0,255));

  _roundCorners(im, s, r: (s*0.175).round());
}

// ═══════════════════════════════════════════════════════════════════════════════
// SDF 7 renderer (shared by B, C, D)
// ═══════════════════════════════════════════════════════════════════════════════

// Returns the signed distance to the "7" stroke outline.
// Negative = inside the stroke, positive = outside.
// The "7" is defined as:
//   Segment 1 (top bar):  (-300,-280) → (260,-280)  thickness=110
//   Segment 2 (diagonal): (260,-280)  → (-60, 340)  thickness=110
// All in normalized space where s=1000 units tall.
double _sdf7(double nx, double ny, {double strokeHW = 110.0}) {
  // Distance to line segment, returns unsigned distance from point to segment
  double segDist(double px, double py, double ax, double ay, double bx, double by) {
    final abx=bx-ax, aby=by-ay;
    final len2=abx*abx+aby*aby;
    if (len2==0) return math.sqrt((px-ax)*(px-ax)+(py-ay)*(py-ay));
    final t=((px-ax)*abx+(py-ay)*aby)/len2;
    final tc=t.clamp(0.0,1.0);
    final qx=ax+tc*abx, qy=ay+tc*aby;
    return math.sqrt((px-qx)*(px-qx)+(py-qy)*(py-qy));
  }
  final d1 = segDist(nx, ny, -300,-280,  260,-280);  // top bar (pulled in on right)
  final d2 = segDist(nx, ny,  260,-280,  -60, 340);  // diagonal (bottom raised & right)
  final d = math.min(d1, d2);
  return d - strokeHW;
}

void _sdfDraw7Fill(img.Image im, int s, {
  required int cx, required int cy, required double scale,
  required img.ColorRgba8 topColor, required img.ColorRgba8 botColor,
}) {
  // 1 normalized unit = scale*s/1000 pixels
  final pxPerUnit = scale * s / 1000.0;
  final pad = (120 * pxPerUnit).ceil();
  final xMin = (cx + (-300) * pxPerUnit).floor() - pad;
  final xMax = (cx + ( 260) * pxPerUnit).ceil()  + pad;
  final yMin = (cy + (-280) * pxPerUnit).floor() - pad;
  final yMax = (cy + ( 340) * pxPerUnit).ceil()  + pad;
  for (int y = yMin; y <= yMax; y++) for (int x = xMin; x <= xMax; x++) {
    if (x<0||x>=im.width||y<0||y>=im.height) continue;
    final nx = (x - cx) / pxPerUnit;
    final ny = (y - cy) / pxPerUnit;
    final d = _sdf7(nx, ny);
    if (d > 2.0) continue;
    final feather = 1.5 / pxPerUnit;
    final alpha = (1.0 - (d / feather).clamp(-1.0, 1.0)) * 0.5 + 0.5;
    if (alpha <= 0) continue;
    final t = ((ny + 280) / 620.0).clamp(0.0, 1.0);
    final r = _li(topColor.r.toInt(), botColor.r.toInt(), t);
    final g = _li(topColor.g.toInt(), botColor.g.toInt(), t);
    final b = _li(topColor.b.toInt(), botColor.b.toInt(), t);
    _blend(im, x, y, img.ColorRgba8(r, g, b, (alpha*255).round().clamp(0,255)));
  }
}

void _sdfDraw7FillHorizontal(img.Image im, int s, {
  required int cx, required int cy, required double scale,
  required img.ColorRgba8 leftColor, required img.ColorRgba8 rightColor,
}) {
  final pxPerUnit = scale * s / 1000.0;
  final pad = (120 * pxPerUnit).ceil();
  final xMin = (cx + (-300) * pxPerUnit).floor() - pad;
  final xMax = (cx + ( 260) * pxPerUnit).ceil()  + pad;
  final yMin = (cy + (-280) * pxPerUnit).floor() - pad;
  final yMax = (cy + ( 340) * pxPerUnit).ceil()  + pad;
  for (int y = yMin; y <= yMax; y++) for (int x = xMin; x <= xMax; x++) {
    if (x<0||x>=im.width||y<0||y>=im.height) continue;
    final nx = (x - cx) / pxPerUnit;
    final ny = (y - cy) / pxPerUnit;
    final d = _sdf7(nx, ny);
    if (d > 2.0) continue;
    final feather = 1.5 / pxPerUnit;
    final alpha = (1.0-(d/feather).clamp(-1.0,1.0))*0.5+0.5;
    if (alpha<=0) continue;
    final t = ((nx + 300) / 560.0).clamp(0.0, 1.0);
    final r=_li(leftColor.r.toInt(),rightColor.r.toInt(),t);
    final g=_li(leftColor.g.toInt(),rightColor.g.toInt(),t);
    final b=_li(leftColor.b.toInt(),rightColor.b.toInt(),t);
    _blend(im,x,y,img.ColorRgba8(r,g,b,(alpha*255).round().clamp(0,255)));
  }
}

void _sdfDraw7Glow(img.Image im, int s, {
  required int cx, required int cy, required double scale,
  required img.ColorRgba8 glowColor, required double glowRadius,
}) {
  final pxPerUnit = scale * s / 1000.0;
  final pad = (120 * pxPerUnit).ceil() + (glowRadius * 2).ceil();
  final xMin = (cx + (-300) * pxPerUnit).floor() - pad;
  final xMax = (cx + ( 260) * pxPerUnit).ceil()  + pad;
  final yMin = (cy + (-280) * pxPerUnit).floor() - pad;
  final yMax = (cy + ( 340) * pxPerUnit).ceil()  + pad;
  for (int y = yMin; y <= yMax; y++) for (int x = xMin; x <= xMax; x++) {
    if (x<0||x>=im.width||y<0||y>=im.height) continue;
    final nx = (x - cx) / pxPerUnit;
    final ny = (y - cy) / pxPerUnit;
    final d = _sdf7(nx, ny);
    final dPx = d * pxPerUnit;
    if (dPx < 0 || dPx > glowRadius * 2) continue;
    final fade = math.exp(-dPx / glowRadius);
    final a = (fade * glowColor.a.toInt()).round().clamp(0,255);
    if (a < 3) continue;
    _blend(im,x,y,img.ColorRgba8(glowColor.r.toInt(),glowColor.g.toInt(),glowColor.b.toInt(),a));
  }
}

void _sdfDraw7GlowBicolor(img.Image im, int s, {
  required int cx, required int cy, required double scale,
  required double glowRadius, required int alpha,
}) {
  final pxPerUnit = scale * s / 1000.0;
  final pad = (120 * pxPerUnit).ceil() + (glowRadius * 2).ceil();
  final xMin = (cx + (-300) * pxPerUnit).floor() - pad;
  final xMax = (cx + ( 260) * pxPerUnit).ceil()  + pad;
  final yMin = (cy + (-280) * pxPerUnit).floor() - pad;
  final yMax = (cy + ( 340) * pxPerUnit).ceil()  + pad;
  for (int y=yMin; y<=yMax; y++) for (int x=xMin; x<=xMax; x++) {
    if (x<0||x>=im.width||y<0||y>=im.height) continue;
    final nx = (x - cx) / pxPerUnit;
    final ny = (y - cy) / pxPerUnit;
    final d=_sdf7(nx,ny); final dPx=d*pxPerUnit;
    if (dPx<0||dPx>glowRadius*2) continue;
    final fade=math.exp(-dPx/glowRadius);
    final a2=(fade*alpha).round().clamp(0,255);
    if (a2<2) continue;
    final hpos=(x-cx)/(s*scale);
    final blueS=(-hpos+0.1).clamp(0.0,0.5)*2;
    final redS=(hpos+0.1).clamp(0.0,0.5)*2;
    if (blueS>0.02) _blend(im,x,y,img.ColorRgba8(30,80,220,(a2*blueS).round().clamp(0,255)));
    if (redS>0.02)  _blend(im,x,y,img.ColorRgba8(220,50,0,(a2*redS).round().clamp(0,255)));
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Shared utilities
// ═══════════════════════════════════════════════════════════════════════════════

void _roundCorners(img.Image im, int s, {required int r}) {
  for (int y=0; y<s; y++) for (int x=0; x<s; x++) {
    int cx2=-1,cy2=-1;
    if (x<r&&y<r){cx2=r;cy2=r;}
    else if(x>=s-r&&y<r){cx2=s-r;cy2=r;}
    else if(x<r&&y>=s-r){cx2=r;cy2=s-r;}
    else if(x>=s-r&&y>=s-r){cx2=s-r;cy2=s-r;}
    if(cx2>=0){final dx=x-cx2,dy=y-cy2;if(dx*dx+dy*dy>r*r) im.setPixel(x,y,img.ColorRgba8(0,0,0,0));}
  }
}

void _composite(img.Image dst, img.Image src, int offX, int offY) {
  for (int y=0; y<src.height; y++) for (int x=0; x<src.width; x++) {
    final dx=offX+x, dy=offY+y;
    if (dx<0||dx>=dst.width||dy<0||dy>=dst.height) continue;
    final sp=src.getPixel(x,y);
    final sa=sp.a.toInt();
    if (sa==0) continue;
    if (sa==255) { dst.setPixel(dx,dy,sp); continue; }
    final dp=dst.getPixel(dx,dy);
    final da=255-sa;
    dst.setPixel(dx,dy,img.ColorRgba8(
      (sp.r.toInt()*sa~/255+dp.r.toInt()*da~/255).clamp(0,255),
      (sp.g.toInt()*sa~/255+dp.g.toInt()*da~/255).clamp(0,255),
      (sp.b.toInt()*sa~/255+dp.b.toInt()*da~/255).clamp(0,255), 255));
  }
}

// ── Minimal bitmap font ────────────────────────────────────────────────────────
// 5-wide × 7-tall glyphs, stored as 7 rows of 5 bits each (MSB = left pixel)

const _fontData = <String, List<int>>{
  'A':[ 0x0e,0x11,0x11,0x1f,0x11,0x11,0x11], 'B':[ 0x1e,0x11,0x11,0x1e,0x11,0x11,0x1e],
  'C':[ 0x0e,0x11,0x10,0x10,0x10,0x11,0x0e], 'D':[ 0x1e,0x09,0x09,0x09,0x09,0x09,0x1e],
  'E':[ 0x1f,0x10,0x10,0x1e,0x10,0x10,0x1f], 'F':[ 0x1f,0x10,0x10,0x1e,0x10,0x10,0x10],
  'G':[ 0x0e,0x11,0x10,0x17,0x11,0x11,0x0e], 'H':[ 0x11,0x11,0x11,0x1f,0x11,0x11,0x11],
  'I':[ 0x0e,0x04,0x04,0x04,0x04,0x04,0x0e], 'J':[ 0x07,0x02,0x02,0x02,0x12,0x12,0x0c],
  'K':[ 0x11,0x12,0x14,0x18,0x14,0x12,0x11], 'L':[ 0x10,0x10,0x10,0x10,0x10,0x10,0x1f],
  'M':[ 0x11,0x1b,0x15,0x11,0x11,0x11,0x11], 'N':[ 0x11,0x19,0x15,0x13,0x11,0x11,0x11],
  'O':[ 0x0e,0x11,0x11,0x11,0x11,0x11,0x0e], 'P':[ 0x1e,0x11,0x11,0x1e,0x10,0x10,0x10],
  'Q':[ 0x0e,0x11,0x11,0x11,0x15,0x12,0x0d], 'R':[ 0x1e,0x11,0x11,0x1e,0x14,0x12,0x11],
  'S':[ 0x0e,0x11,0x10,0x0e,0x01,0x11,0x0e], 'T':[ 0x1f,0x04,0x04,0x04,0x04,0x04,0x04],
  'U':[ 0x11,0x11,0x11,0x11,0x11,0x11,0x0e], 'V':[ 0x11,0x11,0x11,0x11,0x11,0x0a,0x04],
  'W':[ 0x11,0x11,0x11,0x15,0x15,0x1b,0x11], 'X':[ 0x11,0x11,0x0a,0x04,0x0a,0x11,0x11],
  'Y':[ 0x11,0x11,0x0a,0x04,0x04,0x04,0x04], 'Z':[ 0x1f,0x01,0x02,0x04,0x08,0x10,0x1f],
  '0':[ 0x0e,0x11,0x13,0x15,0x19,0x11,0x0e], '1':[ 0x04,0x0c,0x04,0x04,0x04,0x04,0x0e],
  '2':[ 0x0e,0x11,0x01,0x06,0x08,0x10,0x1f], '3':[ 0x1f,0x01,0x02,0x06,0x01,0x11,0x0e],
  '4':[ 0x02,0x06,0x0a,0x12,0x1f,0x02,0x02], '5':[ 0x1f,0x10,0x1e,0x01,0x01,0x11,0x0e],
  '6':[ 0x06,0x08,0x10,0x1e,0x11,0x11,0x0e], '7':[ 0x1f,0x01,0x02,0x04,0x08,0x08,0x08],
  '8':[ 0x0e,0x11,0x11,0x0e,0x11,0x11,0x0e], '9':[ 0x0e,0x11,0x11,0x0f,0x01,0x02,0x0c],
  ' ':[ 0x00,0x00,0x00,0x00,0x00,0x00,0x00],
};

void _drawLabel(img.Image im, int x, int y, int w, String text) {
  const scale = 2; // each pixel = 2×2
  const glyphW = 5, glyphH = 7, gap = 2;
  final charW = glyphW * scale + gap;
  final totalW = text.length * charW - gap;
  final startX = x + (w - totalW) ~/ 2;
  final startY = y + 4;

  for (int ci = 0; ci < text.length; ci++) {
    final ch = text[ci].toUpperCase();
    final glyph = _fontData[ch] ?? _fontData[' ']!;
    for (int row = 0; row < glyphH; row++) {
      for (int col = 0; col < glyphW; col++) {
        if ((glyph[row] >> (glyphW - 1 - col)) & 1 == 0) continue;
        final px = startX + ci * charW + col * scale;
        final py = startY + row * scale;
        for (int dy = 0; dy < scale; dy++) for (int dx = 0; dx < scale; dx++) {
          final fx = px+dx, fy = py+dy;
          if (fx>=0&&fx<im.width&&fy>=0&&fy<im.height) {
            im.setPixel(fx, fy, img.ColorRgba8(220, 220, 220, 255));
          }
        }
      }
    }
  }
}

// ── Primitive helpers ──────────────────────────────────────────────────────────

int _li(num a, num b, double t) => (a + (b - a) * t).round().clamp(0, 255);
double _lf(num a, num b, double t) => a + (b - a) * t;

void _blend(img.Image im, int x, int y, img.ColorRgba8 src) {
  if (x<0||x>=im.width||y<0||y>=im.height) return;
  final sa=src.a.toInt(); if(sa==0) return;
  if(sa==255){im.setPixel(x,y,src);return;}
  final dst=im.getPixel(x,y); final da=255-sa;
  im.setPixel(x,y,img.ColorRgba8(
    (src.r.toInt()*sa~/255+dst.r.toInt()*da~/255).clamp(0,255),
    (src.g.toInt()*sa~/255+dst.g.toInt()*da~/255).clamp(0,255),
    (src.b.toInt()*sa~/255+dst.b.toInt()*da~/255).clamp(0,255),255));
}

void _circBlend(img.Image im, int cx, int cy, int r, img.ColorRgba8 col) {
  for (int dy=-r;dy<=r;dy++) for (int dx=-r;dx<=r;dx++) {
    if(dx*dx+dy*dy<=r*r) _blend(im,cx+dx,cy+dy,col);
  }
}

void _circFill(img.Image im, int cx, int cy, int r, img.ColorRgba8 col) {
  for (int dy=-r;dy<=r;dy++) for (int dx=-r;dx<=r;dx++) {
    if(dx*dx+dy*dy<=r*r){final x=cx+dx,y=cy+dy;if(x>=0&&x<im.width&&y>=0&&y<im.height) im.setPixel(x,y,col);}
  }
}

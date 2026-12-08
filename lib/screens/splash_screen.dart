import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/fnet_theme.dart';
import '../widgets/loading_indicator_m3e.dart';

/// Material 3 Expressive Animated Splash Screen for Fanny Network
/// Storytelling Sequence:
/// 1. Era Purba (Offline): Bukit batu, api unggun, sinyal terputus & kabel lepas.
/// 2. Colok Kabel: Konektor RJ45 meluncur & tersambung dengan percikan energi.
/// 3. Dunia Modern Terkoneksi: Kota modern menyala, tower, satelit orbit & logo FNet.
class SplashScreen extends StatefulWidget {
  final VoidCallback onFinish;
  final String themeColor;
  final bool isDark;

  const SplashScreen({
    super.key,
    required this.onFinish,
    this.themeColor = 'blue',
    this.isDark = true,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _loopCtrl;
  late AnimationController _timelineCtrl;
  bool _hasFinished = false;

  late Animation<double> _enterFade;
  late Animation<double> _exitFade;
  late Animation<double> _exitScale;

  @override
  void initState() {
    super.initState();

    // Continuous ambient motion (flame flicker, satellite orbit, data packets)
    _loopCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    // 3-Act story timeline (~5.6s, tap anywhere to skip)
    _timelineCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5600),
    );

    _enterFade = CurvedAnimation(
      parent: _timelineCtrl,
      curve: const Interval(0.0, 0.12, curve: Curves.easeOut),
    );

    _exitFade = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _timelineCtrl,
        curve: const Interval(0.91, 1.0, curve: Curves.easeIn),
      ),
    );

    _exitScale = Tween<double>(begin: 1.0, end: 1.04).animate(
      CurvedAnimation(
        parent: _timelineCtrl,
        curve: const Interval(0.91, 1.0, curve: Curves.easeInCubic),
      ),
    );

    _timelineCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _completeOnce();
      }
    });

    _timelineCtrl.forward();
  }

  void _completeOnce() {
    if (_hasFinished || !mounted) return;
    _hasFinished = true;
    widget.onFinish();
  }

  @override
  void dispose() {
    _loopCtrl.dispose();
    _timelineCtrl.dispose();
    super.dispose();
  }

  void _skip() {
    if (_hasFinished) return;
    if (_timelineCtrl.value < 0.91) {
      _timelineCtrl
          .animateTo(
            1.0,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeInOut,
          )
          .then((_) => _completeOnce());
    }
  }

  String _getStoryStatus(double t) {
    if (t < 0.12) {
      return 'Era purba — belum ada koneksi internet';
    } else if (t < 0.45) {
      return 'Menyambungkan kabel ke jaringan...';
    } else if (t < 0.86) {
      return 'Dunia modern terhubung • menyiapkan router...';
    } else {
      return 'Siap!';
    }
  }

  IconData _getPhaseIcon(double t) {
    if (t < 0.12) {
      return Icons.wifi_off_rounded;
    } else if (t < 0.45) {
      return Icons.cable_rounded;
    } else {
      return Icons.public_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final seed = FNetTheme.getSeedColor(widget.themeColor);
    final theme = widget.isDark
        ? FNetTheme.darkTheme(seed)
        : FNetTheme.lightTheme(seed);
    final colorScheme = theme.colorScheme;

    return Theme(
      data: theme,
      child: GestureDetector(
        onTap: _skip,
        behavior: HitTestBehavior.opaque,
        child: Scaffold(
          backgroundColor: colorScheme.surface,
        body: SafeArea(
          child: AnimatedBuilder(
            animation: Listenable.merge([_loopCtrl, _timelineCtrl]),
            builder: (context, _) {
              final t = _timelineCtrl.value;
              final loop = _loopCtrl.value;
              final overallOpacity =
                  (_enterFade.value * _exitFade.value).clamp(0.0, 1.0);
              final overallScale = _exitScale.value;

              // Logo emblem rises smoothly after cable connects (t >= 0.44)
              final logoAppear = Curves.easeOutBack.transform(
                ((t - 0.44) / 0.18).clamp(0.0, 1.0),
              );

              // Modern sky transition progress
              final modernFactor = Curves.easeInOut.transform(
                ((t - 0.40) / 0.22).clamp(0.0, 1.0),
              );

              return Opacity(
                opacity: overallOpacity,
                child: Transform.scale(
                  scale: overallScale,
                  child: Center(
                    child: SingleChildScrollView(
                      physics: const NeverScrollableScrollPhysics(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24.0,
                          vertical: 24.0,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 400),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // ==========================================
                              // 1. Illustrated Evolution Stage (Borderless, matches surface)
                              // ==========================================
                              SizedBox(
                                width: double.infinity,
                                height: 220,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Animated Vector Scene:
                                    // Prehistoric -> Plug Cable -> Modern World
                                    Positioned.fill(
                                      child: CustomPaint(
                                        painter: _WorldEvolutionPainter(
                                          t: t,
                                          loop: loop,
                                          colorScheme: colorScheme,
                                          isDark: widget.isDark,
                                        ),
                                      ),
                                    ),

                                    // FNet Badge rising in the Modern World Act
                                    if (logoAppear > 0.01)
                                      Positioned(
                                        top: 20,
                                        child: Opacity(
                                          opacity: logoAppear.clamp(0.0, 1.0),
                                          child: Transform.scale(
                                            scale: 0.72 + (0.28 * logoAppear),
                                            child: SizedBox(
                                              width: 68,
                                              height: 68,
                                              child: Image.asset(
                                                'assets/icons/fnet_logo_badge.png',
                                                fit: BoxFit.contain,
                                                errorBuilder:
                                                    (ctx, err, stack) => Icon(
                                                  Icons.satellite_alt_rounded,
                                                  size: 40,
                                                  color: colorScheme.primary,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 26),

                              // ==========================================
                              // 2. Brand Identity (Material 3 Typography)
                              // ==========================================
                              Text(
                                'Fanny Network',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.4,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 10),

                              // Material 3 Status Badge
                              Chip(
                                avatar: Icon(
                                  _getPhaseIcon(t),
                                  size: 16,
                                  color: modernFactor > 0.5
                                      ? colorScheme.primary
                                      : colorScheme.onSurfaceVariant,
                                ),
                                label: Text(
                                  'MikroTik Network Manager',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: colorScheme.onSecondaryContainer,
                                  ),
                                ),
                                backgroundColor: colorScheme.secondaryContainer,
                                side: BorderSide(
                                  color: colorScheme.outlineVariant,
                                ),
                                shape: const StadiumBorder(),
                              ),

                              const SizedBox(height: 8),

                              Text(
                                'Internet Cepat, Stabil & Terpercaya',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w500,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),

                              const SizedBox(height: 28),

                              // ==========================================
                              // 3. Progress Track & Story Status
                              // ==========================================
                              SizedBox(
                                width: 240,
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        LoadingIndicatorM3E(
                                          size: 18,
                                          color: colorScheme.primary,
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            _getStoryStatus(t),
                                            textAlign: TextAlign.center,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodySmall?.copyWith(
                                              fontWeight: FontWeight.w600,
                                              color: colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: SizedBox(
                                        height: 5,
                                        child: LinearProgressIndicator(
                                          value: (t / 0.91).clamp(0.0, 1.0),
                                          backgroundColor:
                                              colorScheme.surfaceContainerHighest,
                                          valueColor: AlwaysStoppedAnimation<Color>(
                                            modernFactor > 0.5
                                                ? colorScheme.primary
                                                : colorScheme.outline,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 28),

                              Text(
                                'FNet v1.1.0 • Ketuk untuk lewati',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.outline,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ),
    );
  }
}

/// Vector Story Painter:
/// 1. Prehistoric offline landscape (rocky hills, cave hut, campfire, offline icon)
/// 2. Network RJ45 cable gliding in and plugging into the port with spark burst
/// 3. Modern connected world (lit skyline, telecom tower, Wi-Fi waves, satellite orbit)
class _WorldEvolutionPainter extends CustomPainter {
  final double t;
  final double loop;
  final ColorScheme colorScheme;
  final bool isDark;

  _WorldEvolutionPainter({
    required this.t,
    required this.loop,
    required this.colorScheme,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final groundY = h * 0.78;

    // Phase weights
    final modernFade = Curves.easeInOut.transform(
      ((t - 0.40) / 0.22).clamp(0.0, 1.0),
    );
    final ancientFade = 1.0 - modernFade;

    // Cable carry & plug motion starts right away (0.06 -> 0.42)
    final plugProgress = Curves.easeInOutCubic.transform(
      ((t - 0.06) / 0.36).clamp(0.0, 1.0),
    );
    final isPlugged = t >= 0.41;

    // Spark shockwave right at plug-in (0.41 -> 0.62)
    final sparkProgress = ((t - 0.41) / 0.21).clamp(0.0, 1.0);

    // ==========================================
    // LAYER 1: Ground / Horizon (blends seamlessly into Scaffold surface)
    // ==========================================
    final ancientGroundColor = colorScheme.outlineVariant.withValues(
      alpha: isDark ? 0.35 : 0.45,
    );
    final modernGroundColor = colorScheme.primary.withValues(
      alpha: isDark ? 0.20 : 0.14,
    );
    final groundBaseColor = Color.lerp(
      ancientGroundColor,
      modernGroundColor,
      modernFade,
    )!;
    final groundRect = Rect.fromLTWH(0, groundY, w, h - groundY);
    final groundPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          groundBaseColor,
          colorScheme.surface.withValues(alpha: 0.0),
        ],
      ).createShader(groundRect);

    canvas.drawRect(groundRect, groundPaint);
    canvas.drawLine(
      Offset(0, groundY),
      Offset(w, groundY),
      Paint()
        ..color = Color.lerp(
          colorScheme.outlineVariant.withValues(alpha: 0.6),
          colorScheme.primary.withValues(alpha: 0.35),
          modernFade,
        )!
        ..strokeWidth = 1.2,
    );

    // ==========================================
    // LAYER 2: ACT 1 - Prehistoric Offline World
    // ==========================================
    if (ancientFade > 0.01) {
      _paintPrehistoricScene(canvas, w, h, groundY, ancientFade);
    }

    // ==========================================
    // LAYER 3: ACT 3 - Modern Connected World
    // ==========================================
    if (modernFade > 0.01) {
      _paintModernScene(canvas, w, h, groundY, modernFade);
    }

    // ==========================================
    // LAYER 4: ACT 2 - Network Cable & RJ45 Plug
    // ==========================================
    _paintCableConnection(
      canvas,
      w,
      h,
      groundY,
      plugProgress,
      isPlugged,
      sparkProgress,
      modernFade,
    );
  }

  void _paintPrehistoricScene(
    Canvas canvas,
    double w,
    double h,
    double groundY,
    double opacity,
  ) {
    final hillColor = colorScheme.outline.withValues(alpha: 0.35 * opacity);
    final silhouetteColor =
        colorScheme.onSurfaceVariant.withValues(alpha: 0.45 * opacity);

    // Rocky mountains silhouette
    final hillPath = Path()
      ..moveTo(0, groundY)
      ..lineTo(w * 0.16, groundY - 58)
      ..lineTo(w * 0.32, groundY - 22)
      ..lineTo(w * 0.50, groundY - 72)
      ..lineTo(w * 0.68, groundY - 28)
      ..lineTo(w * 0.86, groundY - 50)
      ..lineTo(w, groundY - 12)
      ..lineTo(w, groundY)
      ..close();
    canvas.drawPath(hillPath, Paint()..color = hillColor);

    // Stone cave / primitive hut on left
    final caveRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.12, groundY - 40, 48, 40),
      topLeft: const Radius.circular(24),
      topRight: const Radius.circular(24),
    );
    canvas.drawRRect(caveRect, Paint()..color = silhouetteColor);

    // Dark cave opening
    final doorRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.12 + 15, groundY - 22, 18, 22),
      topLeft: const Radius.circular(10),
      topRight: const Radius.circular(10),
    );
    canvas.drawRRect(
      doorRect,
      Paint()..color = colorScheme.surface.withValues(alpha: 0.85 * opacity),
    );

    // Campfire flickering beside the cave
    final fireX = w * 0.33;
    final flicker = math.sin(loop * math.pi * 6) * 2.5;
    final logPaint = Paint()
      ..color = silhouetteColor
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(fireX - 9, groundY - 1),
      Offset(fireX + 9, groundY - 5),
      logPaint,
    );
    canvas.drawLine(
      Offset(fireX + 9, groundY - 1),
      Offset(fireX - 9, groundY - 5),
      logPaint,
    );

    final outerFlame = Path()
      ..moveTo(fireX - 7, groundY - 5)
      ..quadraticBezierTo(fireX - 8, groundY - 20, fireX, groundY - 25 - flicker)
      ..quadraticBezierTo(fireX + 8, groundY - 20, fireX + 7, groundY - 5)
      ..close();
    canvas.drawPath(
      outerFlame,
      Paint()..color = colorScheme.tertiary.withValues(alpha: 0.78 * opacity),
    );

    // Ancient tree silhouette on right
    final treeX = w * 0.78;
    canvas.drawRect(
      Rect.fromLTWH(treeX - 3, groundY - 34, 6, 34),
      Paint()..color = silhouetteColor,
    );
    canvas.drawCircle(
      Offset(treeX, groundY - 40),
      15,
      Paint()..color = hillColor.withValues(alpha: 0.55 * opacity),
    );
    canvas.drawCircle(
      Offset(treeX - 10, groundY - 32),
      11,
      Paint()..color = hillColor.withValues(alpha: 0.55 * opacity),
    );

    // Offline crossed signal indicator in upper sky
    final cx = w * 0.5;
    final cy = h * 0.25;
    final offPaint = Paint()
      ..color = colorScheme.onSurfaceVariant.withValues(alpha: 0.5 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < 3; i++) {
      final r = 10.0 + (i * 8.0);
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy + 12), radius: r),
        -math.pi * 0.78,
        math.pi * 0.56,
        false,
        offPaint,
      );
    }
    // Slash indicating offline
    canvas.drawLine(
      Offset(cx - 18, cy - 12),
      Offset(cx + 18, cy + 16),
      Paint()
        ..color = colorScheme.error.withValues(alpha: 0.75 * opacity)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
  }

  void _paintModernScene(
    Canvas canvas,
    double w,
    double h,
    double groundY,
    double opacity,
  ) {
    // Soft glowing stars / network nodes in sky
    final nodePaint = Paint()
      ..color = colorScheme.primary.withValues(alpha: 0.35 * opacity);
    final starPositions = [
      Offset(w * 0.14, h * 0.18),
      Offset(w * 0.26, h * 0.12),
      Offset(w * 0.74, h * 0.14),
      Offset(w * 0.87, h * 0.22),
      Offset(w * 0.65, h * 0.28),
    ];
    for (int i = 0; i < starPositions.length; i++) {
      final twinkle = 1.5 + math.sin((loop + i * 0.2) * math.pi * 2) * 0.8;
      canvas.drawCircle(starPositions[i], twinkle, nodePaint);
    }

    // Modern city buildings rising from ground
    final buildings = [
      (x: w * 0.08, width: 28.0, height: 52.0),
      (x: w * 0.17, width: 34.0, height: 74.0),
      (x: w * 0.28, width: 24.0, height: 42.0),
      (x: w * 0.68, width: 28.0, height: 56.0),
      (x: w * 0.77, width: 36.0, height: 80.0),
      (x: w * 0.88, width: 24.0, height: 46.0),
    ];

    final buildingPaint = Paint()
      ..color = colorScheme.primary.withValues(
        alpha: (isDark ? 0.26 : 0.22) * opacity,
      );
    final windowPaint = Paint()
      ..color = colorScheme.primary.withValues(alpha: 0.85 * opacity);

    for (final b in buildings) {
      final currentH = b.height * opacity;
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(b.x, groundY - currentH, b.width, currentH),
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      );
      canvas.drawRRect(rect, buildingPaint);

      // Lit windows inside each building
      if (opacity > 0.4) {
        final cols = b.width > 30 ? 3 : 2;
        final rows = (currentH / 16).floor().clamp(1, 4);
        for (int r = 0; r < rows; r++) {
          for (int c = 0; c < cols; c++) {
            final wx = b.x + 6 + c * 9.0;
            final wy = groundY - currentH + 8 + r * 14.0;
            if (wy + 5 < groundY - 4) {
              canvas.drawRRect(
                RRect.fromRectAndRadius(
                  Rect.fromLTWH(wx, wy, 4.5, 6),
                  const Radius.circular(1.5),
                ),
                windowPaint,
              );
            }
          }
        }
      }
    }

    // Telecom / Network Tower on right-center emitting Wi-Fi waves
    final towerX = w * 0.62;
    final towerTopY = groundY - (66 * opacity);
    final towerPaint = Paint()
      ..color = colorScheme.primary.withValues(alpha: 0.85 * opacity)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(towerX - 10, groundY),
      Offset(towerX, towerTopY),
      towerPaint,
    );
    canvas.drawLine(
      Offset(towerX + 10, groundY),
      Offset(towerX, towerTopY),
      towerPaint,
    );
    canvas.drawLine(
      Offset(towerX - 6, groundY - 22 * opacity),
      Offset(towerX + 6, groundY - 22 * opacity),
      towerPaint,
    );
    canvas.drawCircle(
      Offset(towerX, towerTopY),
      3.5,
      Paint()..color = colorScheme.primary.withValues(alpha: opacity),
    );

    // Animated broadcast rings from tower tip
    final wavePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 3; i++) {
      final p = (loop + i * 0.33) % 1.0;
      final r = 8.0 + p * 26.0;
      wavePaint.color =
          colorScheme.primary.withValues(alpha: (1.0 - p) * 0.55 * opacity);
      canvas.drawArc(
        Rect.fromCircle(center: Offset(towerX, towerTopY), radius: r),
        -math.pi * 0.85,
        math.pi * 0.7,
        false,
        wavePaint,
      );
    }

    // Orbiting satellite gliding across upper arc
    final satAngle = math.pi * 1.15 + (loop * math.pi * 0.7);
    final orbitCenter = Offset(w * 0.5, h * 0.95);
    final satX = orbitCenter.dx + math.cos(satAngle) * (w * 0.44);
    final satY = orbitCenter.dy + math.sin(satAngle) * (h * 0.80);

    if (satY > 14 && satY < h * 0.45) {
      final satPaint = Paint()
        ..color = colorScheme.tertiary.withValues(alpha: 0.9 * opacity)
        ..strokeWidth = 2;
      // Satellite body & solar panels
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(satX, satY), width: 10, height: 7),
          const Radius.circular(2),
        ),
        satPaint,
      );
      canvas.drawLine(
        Offset(satX - 11, satY),
        Offset(satX - 5, satY),
        satPaint,
      );
      canvas.drawLine(
        Offset(satX + 5, satY),
        Offset(satX + 11, satY),
        satPaint,
      );
    }
  }

  void _paintCableConnection(
    Canvas canvas,
    double w,
    double h,
    double groundY,
    double plugProgress,
    bool isPlugged,
    double sparkProgress,
    double modernFade,
  ) {
    final cableY = groundY - 16.0;
    final socketX = w * 0.56;

    // Plug glides from left (w * 0.20) right into socketX (w * 0.56)
    final plugTipX = w * 0.20 + (socketX - w * 0.20) * plugProgress;
    final cableColor = Color.lerp(
      colorScheme.onSurfaceVariant,
      colorScheme.primary,
      modernFade,
    )!;

    // Little character carrying the cable and plugging it into the socket
    final isWalking = t >= 0.06 && !isPlugged;
    final carrierFade = t < 0.56
        ? 1.0
        : (1.0 - ((t - 0.56) / 0.16).clamp(0.0, 1.0));
    final walkPhase = (t * 28.0) * math.pi;
    final stride = isWalking ? math.sin(walkPhase) * 5.0 : 0.0;
    final bounce = isWalking ? math.sin(walkPhase * 2).abs() * 2.2 : 0.0;

    // Left Cable Wire (held by the little person and sagging gently behind)
    final cablePath = Path()
      ..moveTo(0, groundY - 4)
      ..quadraticBezierTo(
        plugTipX * 0.45,
        groundY - 2 + (isWalking ? math.sin(walkPhase) * 2.0 : 0.0),
        plugTipX - 18,
        cableY,
      );
    canvas.drawPath(
      cablePath,
      Paint()
        ..color = cableColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.8
        ..strokeCap = StrokeCap.round,
    );

    // Socket pedestal standing on the ground
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(socketX + 6, cableY + 8, 8, groundY - (cableY + 8)),
        bottomLeft: const Radius.circular(2),
        bottomRight: const Radius.circular(2),
      ),
      Paint()..color = cableColor.withValues(alpha: 0.7),
    );

    // Outgoing cable from socket rightwards across the horizon
    canvas.drawPath(
      Path()
        ..moveTo(socketX + 20, cableY)
        ..quadraticBezierTo(socketX + 34, cableY, socketX + 42, groundY - 6)
        ..lineTo(w, groundY - 6),
      Paint()
        ..color = cableColor.withValues(alpha: isPlugged ? 1.0 : 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round,
    );

    // Socket housing
    final socketBody = RRect.fromRectAndRadius(
      Rect.fromLTWH(socketX, cableY - 8.5, 20, 17),
      const Radius.circular(4),
    );
    canvas.drawRRect(
      socketBody,
      Paint()
        ..color = isPlugged
            ? colorScheme.primaryContainer
            : colorScheme.surfaceContainerHighest,
    );
    canvas.drawRRect(
      socketBody,
      Paint()
        ..color = cableColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // Status LED on socket
    canvas.drawCircle(
      Offset(socketX + 12, cableY),
      2.6,
      Paint()
        ..color = isPlugged ? FNetTheme.emerald : colorScheme.outline,
    );

    // RJ45 Plug Body
    final plugBody = RRect.fromRectAndRadius(
      Rect.fromLTWH(plugTipX - 18, cableY - 7, 16, 14),
      const Radius.circular(3.5),
    );
    canvas.drawRRect(plugBody, Paint()..color = cableColor);

    // Gold/accent RJ45 connector tip
    canvas.drawRect(
      Rect.fromLTWH(plugTipX - 2, cableY - 4.5, 6, 9),
      Paint()
        ..color = isPlugged
            ? colorScheme.primary
            : colorScheme.tertiary.withValues(alpha: 0.9),
    );

    // Draw little person carrying & plugging the RJ45 connector
    if (carrierFade > 0.01) {
      final personX = plugTipX - 25.0;
      final lean = isWalking ? 2.5 : (isPlugged ? 0.5 : 1.5);
      final hipY = groundY - 12.0 - bounce;
      final shoulderY = groundY - 23.0 - bounce;
      final headCenter = Offset(personX + lean, groundY - 33.0 - bounce);

      final limbPaint = Paint()
        ..color = colorScheme.onSurface.withValues(alpha: 0.92 * carrierFade)
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round;

      final bodyColor = Color.lerp(
        colorScheme.secondary,
        colorScheme.primary,
        modernFade,
      )!
          .withValues(alpha: carrierFade);

      // Legs (animated walking stride)
      canvas.drawLine(
        Offset(personX - 1.5, hipY),
        Offset(personX - 2.0 - stride, groundY),
        limbPaint,
      );
      canvas.drawLine(
        Offset(personX + 1.5, hipY),
        Offset(personX + 2.0 + stride, groundY),
        limbPaint,
      );

      // Torso jacket
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(personX + lean * 0.5, (hipY + shoulderY) * 0.5 - 1),
            width: 10,
            height: 14,
          ),
          const Radius.circular(5),
        ),
        Paint()..color = bodyColor,
      );

      // Head
      canvas.drawCircle(
        headCenter,
        5.5,
        Paint()
          ..color = colorScheme.onSurface.withValues(alpha: 0.92 * carrierFade),
      );

      // Arms: hold and push the plug while walking, raise briefly in celebration once plugged
      if (!isPlugged) {
        canvas.drawLine(
          Offset(personX + lean + 2, shoulderY),
          Offset(plugTipX - 11, cableY - 2),
          limbPaint,
        );
        canvas.drawLine(
          Offset(personX + lean - 1, shoulderY + 2),
          Offset(plugTipX - 14, cableY + 3),
          limbPaint,
        );
      } else {
        final cheerLift = (sparkProgress * 6.0).clamp(0.0, 5.0);
        canvas.drawLine(
          Offset(personX + lean + 2, shoulderY),
          Offset(personX + lean + 10, shoulderY - 6 - cheerLift),
          limbPaint,
        );
        canvas.drawLine(
          Offset(personX + lean - 2, shoulderY),
          Offset(personX + lean - 9, shoulderY - 5 - cheerLift),
          limbPaint,
        );
      }
    }

    // Flowing Data Packet Dot along cable after plugged in!
    if (isPlugged) {
      final packetT = (loop * 1.4) % 1.0;
      final packetX = w * packetT;
      final packetY = packetX <= socketX
          ? groundY - 4 + (cableY - (groundY - 4)) * (packetX / socketX).clamp(0.0, 1.0)
          : (packetX <= socketX + 42 ? cableY : groundY - 6);
      canvas.drawCircle(
        Offset(packetX, packetY),
        3.5,
        Paint()..color = colorScheme.onPrimaryContainer,
      );
    }

    // Spark & Shockwave Burst at connection moment!
    if (sparkProgress > 0.0 && sparkProgress < 1.0) {
      final burstAlpha = (1.0 - sparkProgress).clamp(0.0, 1.0);
      final ringRadius = 10.0 + sparkProgress * 44.0;

      canvas.drawCircle(
        Offset(socketX, cableY),
        ringRadius,
        Paint()
          ..color = colorScheme.primary.withValues(alpha: burstAlpha * 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );

      final sparkPaint = Paint()
        ..color = colorScheme.tertiary.withValues(alpha: burstAlpha * 0.9)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;

      for (int i = 0; i < 8; i++) {
        final angle = (i * math.pi) / 4;
        final r1 = 8.0 + sparkProgress * 16.0;
        final r2 = 16.0 + sparkProgress * 26.0;
        canvas.drawLine(
          Offset(
            socketX + math.cos(angle) * r1,
            cableY + math.sin(angle) * r1,
          ),
          Offset(
            socketX + math.cos(angle) * r2,
            cableY + math.sin(angle) * r2,
          ),
          sparkPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WorldEvolutionPainter oldDelegate) {
    return oldDelegate.t != t ||
        oldDelegate.loop != loop ||
        oldDelegate.colorScheme != colorScheme ||
        oldDelegate.isDark != isDark;
  }
}

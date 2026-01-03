import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

void main() => runApp(
  const MaterialApp(debugShowCheckedModeBanner: false, home: View2026()),
);

class View2026 extends StatefulWidget {
  const View2026({super.key});

  @override
  State<View2026> createState() => _View2026State();
}

class _View2026State extends State<View2026> with TickerProviderStateMixin {
  late AnimationController growthController;
  late AnimationController waveController;

  @override
  void initState() {
    super.initState();
    // One-time growth animation for flower, moon ascent, and initial glow
    growthController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..forward();

    // Continuous swaying animation for flower, grass, and star blinking
    waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    growthController.dispose();
    waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF05070A), // Dark background for night sky
      body: Center(
        child: AnimatedBuilder(
          animation: Listenable.merge([growthController, waveController]),
          builder: (BuildContext context, Widget? child) {
            return CustomPaint(
              size: Size(
                MediaQuery.of(context).size.width,
                MediaQuery.of(context).size.height,
              ),
              painter: FlowerPainter(
                growthProgress: growthController.value,
                wavePhase: waveController.value,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Helper class to store star properties
class Star {
  final Offset position;
  final double blinkOffset;
  final double size;
  Star({required this.position, required this.blinkOffset, required this.size});
}

class FlowerPainter extends CustomPainter {
  final double growthProgress;
  final double wavePhase;

  // Lazily initialized list of stars
  List<Star>? _stars;

  FlowerPainter({required this.growthProgress, required this.wavePhase});

  final List<Color> _petalColors = const <Color>[
    Color(0xFFFFB7C5), // Cherry Blossom Pink
    Color(0xFFE6E6FA), // Lavender
    Color(0xFFF08080), // Light Coral
    Color(0xFFADD8E6), // Light Blue
  ];

  /// Generates a list of random stars for the background.
  static List<Star> _generateStars(int count, Size canvasSize) {
    final math.Random random = math.Random(0); //seed for consistent stars
    List<Star> stars = <Star>[];
    for (int i = 0; i < count; i++) {
      stars.add(
        Star(
          position: Offset(
            random.nextDouble() * canvasSize.width,
            random.nextDouble() * canvasSize.height * 0.9,
          ),
          blinkOffset: random.nextDouble() * 2 * math.pi, // For varied blinking
          size: random.nextDouble() * 1.5 + 0.5, // Varying star sizes
        ),
      );
    }
    return stars;
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Initialize stars only once when the size is known
    _stars ??= _generateStars(100, size);

    // Draw background elements first
    _drawStars(canvas, size, wavePhase, _stars!);
    _drawMoon(canvas, size, growthProgress);

    // Root of the flower, now positioned relative to the full grass area
    final Offset root = Offset(size.width / 2, size.height * 0.95);

    // Trunk grows first (0.0 to 0.4 of growthProgress)
    final double trunkGrowProgress = (growthProgress / 0.4).clamp(0.0, 1.0);

    final Paint trunkPaint = Paint()
      ..color = const Color(0xFF3E2723)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 12 * (1.1 - (trunkGrowProgress * 0.3));

    // Realistic trunk curve
    final Path trunkPath = Path()..moveTo(root.dx, root.dy);
    final double sway = math.sin(wavePhase * 2 * math.pi) * 3;

    trunkPath.quadraticBezierTo(
      root.dx - 30 + sway,
      root.dy - size.height * 0.2,
      root.dx,
      root.dy - size.height * 0.4,
    );

    final PathMetric trunkMetric = trunkPath.computeMetrics().first;
    final Path drawnTrunkPath = trunkMetric.extractPath(
      0,
      trunkMetric.length * trunkGrowProgress,
    );
    canvas.drawPath(drawnTrunkPath, trunkPaint);
    _drawGrass(canvas, size, wavePhase);
    if (growthProgress < 0.1) return;

    // Branches and digits setup
    final List<double> branchThresholds = <double>[0.3, 0.35, 0.4, 0.45];
    final List<Offset> branchTargets = <Offset>[
      const Offset(-100, -350),
      const Offset(-30, -380),
      const Offset(40, -380),
      const Offset(100, -350),
    ];
    final List<String> digits = <String>['2', '0', '2', '6'];

    for (int i = 0; i < branchTargets.length; i++) {
      final double startT = branchThresholds[i];
      if (growthProgress < startT) continue;

      final Offset branchOrigin = trunkMetric
          .getTangentForOffset(trunkMetric.length * (0.5 + i * 0.1))!
          .position;

      final double branchProgress = ((growthProgress - startT) / (1.0 - startT))
          .clamp(0.0, 1.0);

      final Offset endPoint = _drawMainBranch(
        canvas,
        branchOrigin,
        root + branchTargets[i],
        branchProgress,
        digits[i],
        i,
      );

      // Flower system starts after branch is halfway grown
      if (branchProgress > 0.4) {
        final double flowerGrow = ((branchProgress - 0.4) / 0.6).clamp(
          0.0,
          1.0,
        );
        _drawDenseFlowers(
          canvas,
          endPoint,
          -math.pi / 2 + (i - 1.5) * 0.5,
          1,
          flowerGrow,
          _petalColors[i],
        );
      }
    }
  }

  /// Draws a collection of stars with a blinking effect.
  void _drawStars(
    Canvas canvas,
    Size size,
    double wavePhase,
    List<Star> stars,
  ) {
    final Paint starPaint = Paint()..color = Colors.white;

    for (final Star star in stars) {
      final double blinkValue = math.sin(
        wavePhase * 2 * math.pi + star.blinkOffset,
      );
      // Pulsate opacity between 0.5 and 1.0 for blinking effect
      final double opacity = 0.5 + (blinkValue * 0.5).clamp(0.0, 0.5);

      starPaint.color = Colors.white.withOpacity(opacity);
      canvas.drawCircle(star.position, star.size, starPaint);
    }
  }

  /// Draws a moon that ascends and glows over time.
  void _drawMoon(Canvas canvas, Size size, double growthProgress) {
    // Moon appears and rises in the second half of the growth animation
    final double moonProgress =
        (growthProgress - 0.5).clamp(0.0, 0.5) *
        2; // Scales to 0.0-1.0 over second half

    if (moonProgress <= 0) return;

    final double startY = size.height * 1.1; // Start below screen
    final double endY = size.height * 0.15; // End near top-left

    final double currentY = lerpDouble(startY, endY, moonProgress)!;
    final double currentX = size.width * 0.15; // Fixed X position

    final double radius = 40.0;
    final double maxBlur = 30.0;
    final double blurRadius = lerpDouble(0.0, maxBlur, moonProgress)!;

    final Paint moonPaint = Paint()
      ..color = Colors.white.withOpacity(0.8)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurRadius);

    canvas.drawCircle(Offset(currentX, currentY), radius, moonPaint);

    // Inner moon for definition
    final Paint innerMoonPaint = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(currentX, currentY), radius * 0.9, innerMoonPaint);
  }

  /// Draws a field of waving grass at the bottom of the screen.
  void _drawGrass(Canvas canvas, Size size, double wavePhase) {
    final double groundY = size.height; // Grass starts from the very bottom
    final Paint grassPaint = Paint()..style = PaintingStyle.fill;

    final math.Random rand = math.Random(123); // Consistent grass pattern

    for (int i = 0; i < 500; i++) {
      // Increased number of blades for denser coverage
      final double x = (rand.nextDouble() * size.width);
      final double height =
          30 + rand.nextDouble() * 60; // Vary height from 30 to 90
      final double width = 2 + rand.nextDouble() * 4; // Vary width

      final double swayMagnitude = 5 + rand.nextDouble() * 5;
      final double sway =
          math.sin(wavePhase * 2 * math.pi + i * 0.1) * swayMagnitude;

      // Vary grass color slightly for realism
      final Color grassColor = HSLColor.fromAHSL(
        1.0,
        90.0 + rand.nextDouble() * 20 - 10, // Hue: green range
        0.7 + rand.nextDouble() * 0.2 - 0.1, // Saturation
        0.3 + rand.nextDouble() * 0.2 - 0.1, // Lightness
      ).toColor();

      grassPaint.color = grassColor;

      final Path bladePath = Path();
      bladePath.moveTo(x - width / 2, groundY);
      bladePath.quadraticBezierTo(
        x + sway,
        groundY - height / 2,
        x + width / 2 + sway,
        groundY - height,
      );
      bladePath.lineTo(x + width / 2, groundY); // Close the path for filling
      bladePath.close();

      canvas.drawPath(bladePath, grassPaint);
    }
  }

  Offset _drawMainBranch(
    Canvas canvas,
    Offset start,
    Offset target,
    double progress,
    String digit,
    int index,
  ) {
    final double sway = math.sin(wavePhase * 2 * math.pi + index) * 8;
    final Path path = Path()..moveTo(start.dx, start.dy);

    path.quadraticBezierTo(
      start.dx + (target.dx - start.dx) / 2 + sway,
      start.dy + (target.dy - start.dy) / 2 - 50,
      target.dx + sway,
      target.dy,
    );

    final PathMetric metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..color = const Color(0xFF4E342E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6 * (1 - progress * 0.5)
        ..strokeCap = StrokeCap.round,
    );

    final Offset currentEnd = metric
        .getTangentForOffset(metric.length * progress)!
        .position;

    if (progress > 0.8) {
      _drawHangingDigit(
        canvas,
        currentEnd,
        digit,
        index,
        (progress - 0.8) / 0.2,
      );
    }
    return currentEnd;
  }

  void _drawDenseFlowers(
    Canvas canvas,
    Offset start,
    double angle,
    int depth,
    double grow,
    Color color,
  ) {
    if (depth > 5 || grow <= 0) return;

    // Use a fixed seed for random generator within the painter for consistent results across repaints
    final math.Random rand = math.Random(start.dx.toInt() + depth);
    double len = (60.0 / depth) * grow;

    Offset end = Offset(
      start.dx +
          len * math.cos(angle + math.sin(wavePhase * 2 * math.pi) * 0.05),
      start.dy + len * math.sin(angle),
    );

    canvas.drawLine(
      start,
      end,
      Paint()
        ..color = const Color(0xFF5D4037)
        ..strokeWidth = 3.0 / depth,
    );

    if (depth >= 3) {
      _drawFlower(canvas, end, grow * 0.8, wavePhase * 2 * math.pi, color);
    }

    if (grow > 0.7) {
      _drawDenseFlowers(canvas, end, angle - 0.4, depth + 1, grow, color);
      _drawDenseFlowers(canvas, end, angle + 0.4, depth + 1, grow, color);
    }
  }

  void _drawHangingDigit(
    Canvas canvas,
    Offset anchor,
    String text,
    int index,
    double alpha,
  ) {
    final double swing = math.sin(wavePhase * 2 * math.pi + index) * 0.2;
    final Offset hangPos = anchor.translate(math.sin(swing) * 20, 60);

    canvas.drawLine(
      anchor,
      hangPos,
      Paint()
        ..color = Colors.white24
        ..strokeWidth = 1,
    );

    canvas.save();
    canvas.translate(hangPos.dx, hangPos.dy);
    canvas.rotate(swing);

    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: 60,
          fontWeight: FontWeight.bold,
          color: Colors.white.withOpacity(alpha),
          shadows: <Shadow>[
            Shadow(color: Colors.pinkAccent.withOpacity(alpha), blurRadius: 20),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    tp.paint(canvas, Offset(-tp.width / 2, 0));
    canvas.restore();
  }

  void _drawFlower(
    Canvas canvas,
    Offset center,
    double scale,
    double rotation,
    Color color,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    canvas.rotate(rotation);

    final Paint p = Paint()..color = color.withOpacity(0.8);
    for (int i = 0; i < 5; i++) {
      canvas.rotate(72 * math.pi / 180);
      canvas.drawOval(Rect.fromLTWH(0, -4, 12, 8), p);
    }
    canvas.drawCircle(Offset.zero, 3, Paint()..color = Colors.yellow);
    canvas.restore();
  }

  @override
  bool shouldRepaint(FlowerPainter oldDelegate) => true;
}

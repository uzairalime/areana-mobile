import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';

class CourtHeroCanvas extends StatelessWidget {
  const CourtHeroCanvas({
    super.key,
    required this.color,
    this.height = 210,
    this.borderRadius,
    this.showGradient = true,
  });

  final Color color;
  final double height;
  final BorderRadius? borderRadius;
  final bool showGradient;

  @override
  Widget build(BuildContext context) {
    final child = SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: .expand,
        children: [
          ColoredBox(color: color),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0x33FFFFFF), Color(0x00000000), Color(0x590D1B14)],
                stops: [0, 0.45, 1],
              ),
            ),
          ),
          CustomPaint(painter: CourtLinesPainter(color)),
          if (showGradient)
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: .topCenter,
                  end: .bottomCenter,
                  colors: [Color(0x660D1B14), Color(0x000D1B14)],
                  stops: [0, 0.42],
                ),
              ),
            ),
        ],
      ),
    );
    if (borderRadius == null) {
      return child;
    }
    return ClipRRect(borderRadius: borderRadius!, child: child);
  }
}

class CourtLinesPainter extends CustomPainter {
  const CourtLinesPainter(this.base);

  final Color base;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.surface.withValues(alpha: 0.28)
      ..style = .stroke
      ..strokeWidth = 1.4
      ..strokeCap = .round;
    final insetX = size.width * 0.08;
    final insetY = size.height * 0.16;
    final rect = Rect.fromLTWH(
      insetX,
      insetY,
      size.width - insetX * 2,
      size.height - insetY * 2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(8)),
      paint,
    );
    canvas.drawLine(
      Offset(size.width / 2, rect.top),
      Offset(size.width / 2, rect.bottom),
      paint,
    );
    canvas.drawCircle(rect.center, rect.shortestSide * 0.16, paint);
    final boxW = rect.width * 0.16;
    final boxH = rect.height * 0.42;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(rect.left, rect.center.dy - boxH / 2, boxW, boxH),
        const Radius.circular(4),
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(rect.right - boxW, rect.center.dy - boxH / 2, boxW, boxH),
        const Radius.circular(4),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CourtLinesPainter oldDelegate) =>
      oldDelegate.base != base;
}

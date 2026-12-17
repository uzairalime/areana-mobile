import 'package:material_ui/material_ui.dart';

/// The Sportivo "S" on its dark brand tile.
class PitchsideMark extends StatelessWidget {
  const PitchsideMark({
    super.key,
    required this.size,
    this.radius,
    this.shadows = const [],
  });

  final double size;
  final double? radius;
  final List<BoxShadow> shadows;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.14),
      decoration: BoxDecoration(
        color: const Color(0xFF012B26),
        borderRadius: BorderRadius.circular(radius ?? size * 28 / 96),
        boxShadow: shadows,
      ),
      child: Image.asset(
        'assets/icon/launch_logo.png',
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      ),
    );
  }
}

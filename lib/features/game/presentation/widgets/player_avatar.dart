import 'package:material_ui/material_ui.dart';

class PlayerAvatar extends StatelessWidget {
  final String name;
  final Color backgroundColor;
  final Color foregroundColor;
  final double size;

  const PlayerAvatar({
    super.key,
    required this.name,
    required this.backgroundColor,
    required this.foregroundColor,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial = trimmed.isNotEmpty ? trimmed[0].toUpperCase() : '?';

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w700,
              fontSize: size * 0.4,
            ),
      ),
    );
  }
}

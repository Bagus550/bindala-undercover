import 'package:material_ui/material_ui.dart';

class PlayerAvatarStyle {
  final String emoji;
  final Color backgroundColor;

  const PlayerAvatarStyle({
    required this.emoji,
    required this.backgroundColor,
  });
}

class PlayerAvatar extends StatelessWidget {
  final String name;
  final String? emoji;
  final Color backgroundColor;
  final Color foregroundColor;
  final double size;

  const PlayerAvatar({
    super.key,
    required this.name,
    this.emoji,
    required this.backgroundColor,
    required this.foregroundColor,
    this.size = 48,
  });

  static const List<String> _emojis = [
    '🕵️',
    '🦊',
    '🐱',
    '🦉',
    '🐼',
    '🐸',
    '🦁',
    '🐙',
    '🦄',
    '🐧',
    '🐯',
    '🐺',
    '🐝',
    '🦋',
    '🦖',
    '🎭',
    '🕶️',
    '🎩',
    '🔮',
    '⚡',
  ];

  static const List<Color> _palette = [
    Color(0xFF005C55), // Deep Teal (Primary)
    Color(0xFFBA0035), // Rose Crimson (Secondary)
    Color(0xFF7F4025), // Burnt Ochre (Tertiary)
    Color(0xFF0F766E), // Teal Container
    Color(0xFF9C573A), // Warm Terracotta
    Color(0xFF1D4ED8), // Cobalt Blue
    Color(0xFF6D28D9), // Royal Violet
    Color(0xFF047857), // Emerald
    Color(0xFFB45309), // Amber
    Color(0xFFBE185D), // Magenta
  ];

  static PlayerAvatarStyle generateForName(String name, {int variant = 0}) {
    final normalized = name.trim().toLowerCase();
    var hash = 0;
    for (final unit in normalized.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }

    final emojiIndex = (hash + variant) % _emojis.length;
    final colorIndex = ((hash ~/ 7) + variant * 3) % _palette.length;

    return PlayerAvatarStyle(
      emoji: _emojis[emojiIndex],
      backgroundColor: _palette[colorIndex],
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final hasEmoji = emoji != null && emoji!.trim().isNotEmpty;
    final display = hasEmoji
        ? emoji!.trim()
        : (trimmed.isNotEmpty ? trimmed[0].toUpperCase() : '?');

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        display,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: foregroundColor,
          fontWeight: FontWeight.w700,
          fontSize: hasEmoji ? size * 0.48 : size * 0.4,
        ),
      ),
    );
  }
}

import 'role_type.dart';

class Player {
  final String id;
  final String name;
  final RoleType role;
  final String? secretWord;
  final bool isAlive;
  final String? avatarEmoji;
  final int? avatarColorValue;

  const Player({
    required this.id,
    required this.name,
    required this.role,
    required this.secretWord,
    this.isAlive = true,
    this.avatarEmoji,
    this.avatarColorValue,
  });

  Player copyWith({
    String? id,
    String? name,
    RoleType? role,
    String? secretWord,
    bool? isAlive,
    String? avatarEmoji,
    int? avatarColorValue,
  }) {
    return Player(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      secretWord: secretWord ?? this.secretWord,
      isAlive: isAlive ?? this.isAlive,
      avatarEmoji: avatarEmoji ?? this.avatarEmoji,
      avatarColorValue: avatarColorValue ?? this.avatarColorValue,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Player &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          role == other.role &&
          secretWord == other.secretWord &&
          isAlive == other.isAlive &&
          avatarEmoji == other.avatarEmoji &&
          avatarColorValue == other.avatarColorValue;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    role,
    secretWord,
    isAlive,
    avatarEmoji,
    avatarColorValue,
  );
}

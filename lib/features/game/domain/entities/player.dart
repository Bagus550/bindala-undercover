import 'role_type.dart';

class Player {
  final String id;
  final String name;
  final RoleType role;
  final String? secretWord;
  final bool isAlive;

  const Player({
    required this.id,
    required this.name,
    required this.role,
    required this.secretWord,
    this.isAlive = true,
  });

  Player copyWith({
    String? id,
    String? name,
    RoleType? role,
    String? secretWord,
    bool? isAlive,
  }) {
    return Player(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      secretWord: secretWord ?? this.secretWord,
      isAlive: isAlive ?? this.isAlive,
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
          isAlive == other.isAlive;

  @override
  int get hashCode => Object.hash(id, name, role, secretWord, isAlive);
}

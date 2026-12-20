abstract class Failure {
  final String message;

  const Failure(this.message);
}

class AssetFailure extends Failure {
  const AssetFailure(super.message);
}

class GameRuleFailure extends Failure {
  const GameRuleFailure(super.message);
}

class InvalidInputFailure extends Failure {
  const InvalidInputFailure(super.message);
}

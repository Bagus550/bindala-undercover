import '../error/failures.dart';

sealed class Result<T> {
  const Result();
}

final class Success<T> extends Result<T> {
  final T data;

  const Success(this.data);
}

final class FailureResult<T> extends Result<T> {
  final Failure failure;

  const FailureResult(this.failure);
}

abstract interface class UseCase<Output, Params> {
  Future<Result<Output>> call(Params params);
}

final class NoParams {
  const NoParams();
}

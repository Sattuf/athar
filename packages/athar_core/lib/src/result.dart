/// Explicit success/failure for repository and use-case boundaries. No exceptions cross a layer.
sealed class Result<T> {
  const Result();
  R fold<R>(R Function(T value) ok, R Function(Failure failure) err) => switch (this) {
        Ok<T>(:final value) => ok(value),
        Err<T>(:final failure) => err(failure),
      };
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);
  final Failure failure;
}

/// Failures the UI knows how to explain in Arabic. Add cases here, never throw raw errors upward.
sealed class Failure {
  const Failure(this.debugMessage);
  final String debugMessage;
}

final class NotFound extends Failure { const NotFound(super.debugMessage); }
final class PackMissing extends Failure { const PackMissing(super.debugMessage); }
final class PackCorrupt extends Failure { const PackCorrupt(super.debugMessage); }
final class Offline extends Failure { const Offline(super.debugMessage); }
final class StorageFailure extends Failure { const StorageFailure(super.debugMessage); }
/// A pack failed a safety check (hash, meta, drafts in a release build, downgrade). It is never opened.
final class PackRejected extends Failure { const PackRejected(super.debugMessage); }

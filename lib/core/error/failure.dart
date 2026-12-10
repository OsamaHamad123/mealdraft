/// Everything that can go wrong, as the app understands it. Screens decide
/// what to say; nothing here is user-facing text.
sealed class Failure {
  const new();
}

/// The file can't be read as a picture, or is far too big.
final class PhotoRejected extends Failure {
  const new();
}

/// Camera or gallery access was refused by the user or the system.
final class PhotoAccessDenied extends Failure {
  const new();
}

/// The AI can't answer now. The user can still fill the form by hand.
final class ServiceDown extends Failure {
  const new();
}

final class Unexpected extends Failure {
  const new();
}

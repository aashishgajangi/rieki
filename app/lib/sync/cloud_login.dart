import 'package:flutter/widgets.dart';

/// The owner's login for the cloud (docs/10-cloud.md): mobile OTP or Google
/// through Firebase Authentication, on Android only. Used only when the owner
/// turns the cloud on or restores a book — never otherwise.
///
/// Null until a build has the Firebase login; then the cloud card stays
/// hidden (unless this device already uses the cloud).
abstract class OwnerLogin {
  static OwnerLogin? instance;

  /// Signs the owner in and returns a fresh Firebase ID token, or null when
  /// they cancelled.
  Future<String?> idToken(BuildContext context);
}

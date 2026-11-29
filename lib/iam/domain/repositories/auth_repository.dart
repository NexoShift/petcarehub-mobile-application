import '../model/account_type.dart';
import '../model/account_type_required_exception.dart';
import '../model/user_session.dart';

/// Puerto de IAM. La implementación HTTP vive en infrastructure (AuthApi),
/// y en los tests se reemplaza por un fake.
abstract interface class AuthRepository {
  Future<void> signUp({
    required String email,
    required String password,
    required AccountType accountType,
  });

  Future<UserSession> signIn({required String email, required String password});

  /// POST /authentication/google-sign-in con el idToken de Google.
  /// La primera vez sin [accountType] lanza [AccountTypeRequiredException].
  Future<UserSession> signInWithGoogle({required String idToken, AccountType? accountType});

  /// Pide el correo de recuperación. El enlace abre la web (reset-password).
  Future<void> requestPasswordRecovery(String email);

  /// PUT /users/{userId}/password. Un 400 significa que la contraseña actual no coincide.
  Future<void> changePassword({
    required int userId,
    required String currentPassword,
    required String newPassword,
  });

  /// Valida un token guardado con GET /users/me y devuelve la sesión actualizada.
  Future<UserSession> restore(String token);
}

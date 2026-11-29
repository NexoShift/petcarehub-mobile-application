/// El correo de Google aún no tiene cuenta: hay que preguntar si es dueño o
/// clínica y volver a enviar el mismo idToken con ese tipo (422 del backend).
class AccountTypeRequiredException implements Exception {
  const AccountTypeRequiredException();

  @override
  String toString() => 'AccountTypeRequiredException';
}

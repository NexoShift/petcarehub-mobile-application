import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/error_banner.dart';
import '../../application/iam_store.dart';
import '../../domain/model/account_type.dart';
import '../../domain/model/account_type_required_exception.dart';
import '../../infrastructure/google/google_identity.dart';
import '../auth_error_messages.dart';
import 'account_type_card.dart';

/// "o continúa con Google" para el inicio de sesión y el registro.
///
/// Con [accountType] (registro) la cuenta nueva se crea con ese tipo. Sin él
/// (inicio de sesión), si el correo de Google aún no tiene cuenta se pregunta
/// si es dueño o clínica y se reenvía el mismo idToken.
class GoogleSignInSection extends StatefulWidget {
  const GoogleSignInSection({super.key, this.accountType, this.canStart});

  final AccountType? accountType;

  /// Lo usa el registro para exigir antes los términos; false no abre Google.
  final bool Function()? canStart;

  @override
  State<GoogleSignInSection> createState() => _GoogleSignInSectionState();
}

class _GoogleSignInSectionState extends State<GoogleSignInSection> {
  late final GoogleIdentity _google = context.read<GoogleIdentity>();
  StreamSubscription<String>? _webTokens;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_google.isConfigured && _google.usesWebButton) {
      _webTokens = _google.webIdTokens.listen(_send);
    }
  }

  @override
  void dispose() {
    _webTokens?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    if (_loading || !(widget.canStart?.call() ?? true)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final token = await _google.signIn();
      if (token != null) {
        await _send(token);
        return;
      }
    } catch (error) {
      if (mounted) setState(() => _error = AuthErrorMessages.google(error));
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _send(String idToken) async {
    final iam = context.read<IamStore>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      try {
        await iam.signInWithGoogle(idToken: idToken, accountType: widget.accountType);
      } on AccountTypeRequiredException {
        if (!mounted) return;
        setState(() => _loading = false);
        final type = await showGoogleAccountTypeSheet(context);
        if (type == null || !mounted) return;
        setState(() => _loading = true);
        await iam.signInWithGoogle(idToken: idToken, accountType: type);
      }
      // El router escucha IamStore y lleva al inicio o a completar el perfil.
    } catch (error) {
      if (mounted) setState(() => _error = AuthErrorMessages.google(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_google.isConfigured) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text('o', style: text.bodySmall?.copyWith(color: AppColors.textMuted)),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 16),
        if (_google.usesWebButton)
          Center(child: _loading ? const CircularProgressIndicator() : _google.webButton())
        else
          OutlinedButton.icon(
            key: const Key('google.signIn'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _loading ? null : _start,
            icon: _loading
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('G', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: AppColors.navy)),
            label: const Text('Continuar con Google'),
          ),
        if (_error != null) ...[const SizedBox(height: 12), ErrorBanner(_error!)],
      ],
    );
  }
}

/// Primera vez con Google: ¿la cuenta es de dueño o de clínica?
Future<AccountType?> showGoogleAccountTypeSheet(BuildContext context) {
  return showModalBottomSheet<AccountType>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Es tu primera vez con Google',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text('Elige tu perfil para crear la cuenta.'),
            const SizedBox(height: 16),
            AccountTypeCard(
              key: const Key('google.type.petOwner'),
              icon: Icons.pets,
              title: 'Dueño de Mascota',
              badge: 'TUTOR',
              description: 'Accede al historial de tus mascotas y resúmenes con IA',
              selected: false,
              onTap: () => Navigator.pop(context, AccountType.petOwner),
            ),
            const SizedBox(height: 12),
            AccountTypeCard(
              key: const Key('google.type.clinic'),
              icon: Icons.medical_services_outlined,
              title: 'Médico Veterinario',
              badge: 'CLÍNICO',
              description: 'Registra consultas, prescribe y utiliza asistencia diagnóstica',
              selected: false,
              onTap: () => Navigator.pop(context, AccountType.clinic),
            ),
          ],
        ),
      ),
    ),
  );
}

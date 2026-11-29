import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/infrastructure/environment.dart';
import 'google_web_button_stub.dart' if (dart.library.js_interop) 'google_web_button.dart';

/// Puerto para obtener el idToken de Google. La vista no conoce el paquete
/// google_sign_in, y en los tests se reemplaza por un fake.
abstract interface class GoogleIdentity {
  /// false si la app se compiló sin GOOGLE_WEB_CLIENT_ID: no se ofrece Google.
  bool get isConfigured;

  /// En la web Google exige su propio botón; en Android e iOS se abre con [signIn].
  bool get usesWebButton;

  /// Abre la cuenta de Google del teléfono. null si el usuario cancela.
  Future<String?> signIn();

  /// idTokens que entrega el botón web de Google.
  Stream<String> get webIdTokens;

  /// El botón oficial de Google (solo web).
  Widget webButton();

  Future<void> signOut();
}

/// Implementación con el paquete oficial google_sign_in 7.
class GoogleSignInIdentity implements GoogleIdentity {
  GoogleSignInIdentity({this._clientId = Environment.googleWebClientId});

  final String _clientId;
  final _tokens = StreamController<String>.broadcast();
  Future<void>? _ready;

  GoogleSignIn get _google => GoogleSignIn.instance;

  @override
  bool get isConfigured => _clientId.isNotEmpty;

  @override
  bool get usesWebButton => kIsWeb;

  Future<void> _initialize() => _ready ??= _google
      .initialize(
        // Web: el Client ID web es el del botón. Android: va como serverClientId.
        clientId: kIsWeb ? _clientId : null,
        serverClientId: kIsWeb ? null : _clientId,
      )
      .then((_) {
        _google.authenticationEvents.listen((event) {
          if (event is GoogleSignInAuthenticationEventSignIn) {
            final token = event.user.authentication.idToken;
            if (token != null) _tokens.add(token);
          }
        }, onError: (Object _) {});
      });

  @override
  Future<String?> signIn() async {
    await _initialize();
    try {
      final account = await _google.authenticate();
      return account.authentication.idToken;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Stream<String> get webIdTokens {
    unawaited(_initialize());
    return _tokens.stream;
  }

  @override
  Widget webButton() => FutureBuilder<void>(
        future: _initialize(),
        builder: (context, snapshot) => snapshot.connectionState == ConnectionState.done
            ? renderGoogleWebButton()
            : const SizedBox(height: 44),
      );

  @override
  Future<void> signOut() async {
    if (!isConfigured || _ready == null) return;
    await _google.signOut();
  }
}

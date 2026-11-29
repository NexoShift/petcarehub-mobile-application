import 'package:google_sign_in_web/web_only.dart' as web;
import 'package:material_ui/material_ui.dart';

/// Botón oficial de Google Identity Services (la web no permite un botón propio).
Widget renderGoogleWebButton() => web.renderButton(
      configuration: web.GSIButtonConfiguration(
        text: web.GSIButtonText.continueWith,
        shape: web.GSIButtonShape.pill,
        size: web.GSIButtonSize.large,
        locale: 'es',
        minimumWidth: 320,
      ),
    );

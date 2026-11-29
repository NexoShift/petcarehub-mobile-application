import 'package:url_launcher/url_launcher.dart';

/// Abre enlaces fuera de la app (la página de pago de Stripe Checkout).
/// Es una interfaz para que los tests no abran un navegador.
abstract interface class LinkLauncher {
  /// true si el sistema pudo abrir el enlace.
  Future<bool> open(Uri uri);
}

/// Implementación real con url_launcher: abre el navegador del teléfono
/// (o una pestaña nueva en la web), nunca un WebView embebido, porque
/// Stripe no permite cobrar dentro de un WebView.
class UrlLinkLauncher implements LinkLauncher {
  const UrlLinkLauncher();

  @override
  Future<bool> open(Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication);
}

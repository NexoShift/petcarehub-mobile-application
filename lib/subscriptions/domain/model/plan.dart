import 'subscriber_type.dart';

/// Plan de suscripción (GET /plans). Los límites vienen del backend: la app
/// nunca los inventa.
class Plan {
  const Plan({
    required this.id,
    required this.code,
    required this.name,
    required this.subscriberType,
    required this.isPremium,
    required this.monthlyPrice,
    required this.currency,
    this.maxPets,
    this.maxVeterinarians,
    this.monthlyComputerVisionCredits = 0,
    this.monthlyLlmCredits = 0,
  });

  final int id;

  /// PET_OWNER_BASIC, PET_OWNER_PREMIUM, CLINIC_BASIC o CLINIC_PREMIUM.
  final String code;
  final String name;
  final SubscriberType subscriberType;
  final bool isPremium;
  final double monthlyPrice;

  /// "PEN".
  final String currency;

  /// null cuando el plan no limita (o no aplica a ese tipo de cuenta).
  final int? maxPets;
  final int? maxVeterinarians;
  final int monthlyComputerVisionCredits;
  final int monthlyLlmCredits;

  /// "S/ 29.90" para PEN; "USD 9.90" para otras monedas.
  String get priceLabel {
    final symbol = currency == 'PEN' ? 'S/' : currency;
    return '$symbol ${monthlyPrice.toStringAsFixed(2)}';
  }

  /// Beneficios para mostrar en la tarjeta del plan.
  List<String> get features => [
        if (subscriberType == SubscriberType.petOwner && maxPets != null)
          maxPets == 1 ? '1 mascota' : 'Hasta $maxPets mascotas',
        if (subscriberType == SubscriberType.clinic && maxVeterinarians != null)
          maxVeterinarians == 1 ? '1 veterinario' : 'Hasta $maxVeterinarians veterinarios',
        if (monthlyLlmCredits > 0) '$monthlyLlmCredits consultas al asistente IA al mes',
        if (monthlyComputerVisionCredits > 0)
          '$monthlyComputerVisionCredits análisis de imágenes al mes',
      ];
}

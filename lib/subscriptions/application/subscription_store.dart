import 'package:flutter/foundation.dart';

import '../../shared/domain/api_error.dart';
import '../../shared/infrastructure/link_launcher.dart';
import '../domain/model/ai_credits.dart';
import '../domain/model/plan.dart';
import '../domain/model/subscriber_type.dart';
import '../domain/model/subscription.dart';
import '../domain/repositories/subscriptions_repository.dart';

enum SubscriptionLoadStatus { idle, loading, loaded, error }

/// Plan de la cuenta autenticada y el flujo de pago con Stripe Checkout.
///
/// La app nunca marca un pago como hecho: abre Stripe y, al volver, vuelve a
/// leer la suscripción que el webhook de Stripe actualizó en el backend.
class SubscriptionStore extends ChangeNotifier {
  SubscriptionStore({
    required this._repository,
    required this._launcher,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final SubscriptionsRepository _repository;
  final LinkLauncher _launcher;
  final DateTime Function() _clock;

  SubscriptionLoadStatus _status = SubscriptionLoadStatus.idle;
  List<Plan> _plans = const [];
  Subscription? _subscription;
  String? _error;
  int? _checkoutPlanId;
  bool _updatingRenewal = false;
  int? _accountId;
  AiCredits? _credits;

  SubscriptionLoadStatus get status => _status;
  List<Plan> get plans => _plans;
  Subscription? get subscription => _subscription;
  String? get error => _error;

  /// Plan cuyo pago se está preparando (para el spinner de su botón).
  int? get checkoutPlanId => _checkoutPlanId;
  bool get updatingRenewal => _updatingRenewal;

  bool get isLoaded => _status == SubscriptionLoadStatus.loaded;

  /// Créditos de IA del periodo; null si aún no se leen o no hay plan activo.
  AiCredits? get credits => _credits;

  /// Lee los créditos de IA. Sin plan activo el backend responde 403: quedan en null.
  Future<AiCredits?> loadCredits(int accountId) async {
    try {
      _credits = await _repository.getAiCredits(accountId);
    } on ApiError {
      _credits = null;
    }
    notifyListeners();
    return _credits;
  }

  /// Igual que el backend: ACTIVE y dentro del periodo pagado.
  bool get hasActivePlan => _subscription?.isActiveAt(_clock()) ?? false;

  Plan? get currentPlan => _plans.where((p) => p.id == _subscription?.planId).firstOrNull;

  /// Se puede elegir (o cambiar) plan: no hay suscripción, nunca se pagó o ya terminó.
  bool get canChoosePlan {
    final subscription = _subscription;
    return subscription == null || subscription.isPending || subscription.hasEnded;
  }

  Future<void> load({
    required int accountId,
    required SubscriberType subscriberType,
    bool force = false,
  }) async {
    if (_status == SubscriptionLoadStatus.loading) return;
    if (!force && _status == SubscriptionLoadStatus.loaded && _accountId == accountId) return;
    _accountId = accountId;
    _status = SubscriptionLoadStatus.loading;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _repository.getPlans(subscriberType),
        _repository.getSubscription(accountId),
      ]);
      _plans = results[0] as List<Plan>;
      _subscription = results[1] as Subscription?;
      _status = SubscriptionLoadStatus.loaded;
    } on ApiError catch (error) {
      _error = error.message;
      _status = SubscriptionLoadStatus.error;
    }
    notifyListeners();
  }

  /// Vuelve a leer solo la suscripción (al regresar de Stripe). No muestra carga.
  Future<Subscription?> refresh(int accountId) async {
    try {
      _subscription = await _repository.getSubscription(accountId);
      _error = null;
    } on ApiError catch (error) {
      _error = error.message;
    }
    notifyListeners();
    return _subscription;
  }

  /// Elige [plan] y abre Stripe Checkout para pagarlo.
  ///
  /// Si la cuenta ya tiene una suscripción PENDING del mismo plan, reutiliza su
  /// checkout; si es de otro plan o ya terminó, el POST la cambia o la reinicia.
  Future<void> choosePlan({required int accountId, required Plan plan}) async {
    if (!canChoosePlan) {
      throw const ApiError(status: 409, message: 'Tu plan actual sigue vigente.');
    }
    _checkoutPlanId = plan.id;
    notifyListeners();
    try {
      final current = _subscription;
      if (current == null || current.hasEnded || current.planId != plan.id) {
        _subscription = await _repository.subscribe(accountId: accountId, planId: plan.id);
      }
      final session = await _repository.createCheckoutSession(accountId);
      final opened = await _launcher.open(session.checkoutUrl);
      if (!opened) {
        throw const ApiError(status: 0, message: 'No se pudo abrir la página de pago.');
      }
    } finally {
      _checkoutPlanId = null;
      notifyListeners();
    }
  }

  /// Programa la cancelación al final del periodo (o la revierte).
  Future<void> setCancelAtPeriodEnd({required int accountId, required bool cancel}) async {
    _updatingRenewal = true;
    notifyListeners();
    try {
      await _repository.setCancelAtPeriodEnd(accountId: accountId, cancel: cancel);
      _subscription = await _repository.getSubscription(accountId);
    } finally {
      _updatingRenewal = false;
      notifyListeners();
    }
  }

  void clear() {
    _status = SubscriptionLoadStatus.idle;
    _plans = const [];
    _subscription = null;
    _error = null;
    _checkoutPlanId = null;
    _updatingRenewal = false;
    _accountId = null;
    _credits = null;
    notifyListeners();
  }
}

import '../../../iam/domain/model/account_type.dart';

/// Quién paga el plan. Coincide con el enum SubscriberType del backend.
enum SubscriberType {
  petOwner('PET_OWNER'),
  clinic('CLINIC');

  const SubscriberType(this.apiValue);

  final String apiValue;

  static SubscriberType fromApi(String value) =>
      SubscriberType.values.firstWhere((type) => type.apiValue == value);

  /// Un dueño ve los planes de dueño; una clínica, los de clínica.
  static SubscriberType of(AccountType accountType) =>
      accountType == AccountType.petOwner ? SubscriberType.petOwner : SubscriberType.clinic;
}

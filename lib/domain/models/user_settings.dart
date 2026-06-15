import 'package:equatable/equatable.dart';

class UserSettings extends Equatable {
  const UserSettings({
    required this.userId,
    required this.businessName,
    this.contactName,
    this.phone,
    this.email,
    this.address,
    required this.defaultTaxRate,
    required this.defaultValidityDays,
    required this.defaultExecutionDays,
    required this.nextBudgetNumber,
    required this.createdAt,
    required this.updatedAt,
  });

  final String userId;
  final String businessName;
  final String? contactName;
  final String? phone;
  final String? email;
  final String? address;
  final double defaultTaxRate;
  final int defaultValidityDays;
  final int defaultExecutionDays;
  final int nextBudgetNumber;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserSettings copyWith({
    String? businessName,
    String? contactName,
    String? phone,
    String? email,
    String? address,
    double? defaultTaxRate,
    int? defaultValidityDays,
    int? defaultExecutionDays,
    int? nextBudgetNumber,
    DateTime? updatedAt,
  }) {
    return UserSettings(
      userId: userId,
      businessName: businessName ?? this.businessName,
      contactName: contactName ?? this.contactName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      defaultTaxRate: defaultTaxRate ?? this.defaultTaxRate,
      defaultValidityDays: defaultValidityDays ?? this.defaultValidityDays,
      defaultExecutionDays: defaultExecutionDays ?? this.defaultExecutionDays,
      nextBudgetNumber: nextBudgetNumber ?? this.nextBudgetNumber,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'business_name': businessName,
        'contact_name': contactName,
        'phone': phone,
        'email': email,
        'address': address,
        'default_tax_rate': defaultTaxRate,
        'default_validity_days': defaultValidityDays,
        'default_execution_days': defaultExecutionDays,
        'next_budget_number': nextBudgetNumber,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory UserSettings.fromJson(Map<String, dynamic> json) {
    return UserSettings(
      userId: json['user_id'] as String,
      businessName: (json['business_name'] as String?) ?? 'Mi Negocio',
      contactName: json['contact_name'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      address: json['address'] as String?,
      defaultTaxRate: _toDouble(json['default_tax_rate']) ?? 0.19,
      defaultValidityDays: (json['default_validity_days'] as num?)?.toInt() ?? 5,
      defaultExecutionDays: (json['default_execution_days'] as num?)?.toInt() ?? 3,
      nextBudgetNumber: (json['next_budget_number'] as num?)?.toInt() ?? 1,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  @override
  List<Object?> get props => [
        userId,
        businessName,
        contactName,
        phone,
        email,
        address,
        defaultTaxRate,
        defaultValidityDays,
        defaultExecutionDays,
        nextBudgetNumber,
        createdAt,
        updatedAt,
      ];
}

double? _toDouble(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

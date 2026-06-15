import 'package:equatable/equatable.dart';

import 'budget_item.dart';
import 'client.dart';

enum BudgetStatus {
  draft('draft', 'Borrador'),
  sent('sent', 'Enviado'),
  accepted('accepted', 'Aceptado'),
  rejected('rejected', 'Rechazado'),
  expired('expired', 'Vencido');

  const BudgetStatus(this.code, this.label);
  final String code;
  final String label;

  static BudgetStatus fromCode(String? code) {
    return BudgetStatus.values.firstWhere(
      (s) => s.code == code,
      orElse: () => BudgetStatus.draft,
    );
  }
}

class Budget extends Equatable {
  const Budget({
    required this.id,
    required this.userId,
    required this.clientId,
    required this.number,
    required this.date,
    required this.validityDays,
    required this.executionDays,
    required this.subtotal,
    required this.taxRate,
    required this.taxAmount,
    required this.total,
    required this.materialsNote,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.items = const [],
    this.client,
  });

  final String id;
  final String userId;
  final String? clientId;
  final int number;
  final DateTime date;
  final int validityDays;
  final int executionDays;
  final int subtotal;
  final double taxRate;
  final int taxAmount;
  final int total;
  final String materialsNote;
  final BudgetStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<BudgetItem> items;
  final Client? client;

  String get formattedNumber => '#${number.toString().padLeft(4, '0')}';

  Budget copyWith({
    String? clientId,
    int? number,
    DateTime? date,
    int? validityDays,
    int? executionDays,
    int? subtotal,
    double? taxRate,
    int? taxAmount,
    int? total,
    String? materialsNote,
    BudgetStatus? status,
    DateTime? updatedAt,
    List<BudgetItem>? items,
    Client? client,
  }) {
    return Budget(
      id: id,
      userId: userId,
      clientId: clientId ?? this.clientId,
      number: number ?? this.number,
      date: date ?? this.date,
      validityDays: validityDays ?? this.validityDays,
      executionDays: executionDays ?? this.executionDays,
      subtotal: subtotal ?? this.subtotal,
      taxRate: taxRate ?? this.taxRate,
      taxAmount: taxAmount ?? this.taxAmount,
      total: total ?? this.total,
      materialsNote: materialsNote ?? this.materialsNote,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      items: items ?? this.items,
      client: client ?? this.client,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'client_id': clientId,
        'number': number,
        'date': _dateOnly(date),
        'validity_days': validityDays,
        'execution_days': executionDays,
        'subtotal': subtotal,
        'tax_rate': taxRate,
        'tax_amount': taxAmount,
        'total': total,
        'materials_note': materialsNote,
        'status': status.code,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory Budget.fromJson(Map<String, dynamic> json) {
    return Budget(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      clientId: json['client_id'] as String?,
      number: (json['number'] as num).toInt(),
      date: DateTime.parse(json['date'] as String),
      validityDays: (json['validity_days'] as num?)?.toInt() ?? 5,
      executionDays: (json['execution_days'] as num?)?.toInt() ?? 3,
      subtotal: (json['subtotal'] as num?)?.round() ?? 0,
      taxRate: (json['tax_rate'] as num?)?.toDouble() ?? 0.19,
      taxAmount: (json['tax_amount'] as num?)?.round() ?? 0,
      total: (json['total'] as num?)?.round() ?? 0,
      materialsNote: (json['materials_note'] as String?) ?? '',
      status: BudgetStatus.fromCode(json['status'] as String?),
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  static String _dateOnly(DateTime date) {
    final iso = date.toIso8601String();
    return iso.substring(0, 10);
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        clientId,
        number,
        date,
        validityDays,
        executionDays,
        subtotal,
        taxRate,
        taxAmount,
        total,
        materialsNote,
        status,
        createdAt,
        updatedAt,
        items,
        client,
      ];
}

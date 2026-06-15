import 'package:equatable/equatable.dart';

class BudgetItem extends Equatable {
  const BudgetItem({
    required this.id,
    required this.budgetId,
    required this.description,
    required this.position,
    required this.createdAt,
  });

  final String id;
  final String budgetId;
  final String description;
  final int position;
  final DateTime createdAt;

  BudgetItem copyWith({
    String? description,
    int? position,
  }) {
    return BudgetItem(
      id: id,
      budgetId: budgetId,
      description: description ?? this.description,
      position: position ?? this.position,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'budget_id': budgetId,
        'description': description,
        'position': position,
        'created_at': createdAt.toIso8601String(),
      };

  factory BudgetItem.fromJson(Map<String, dynamic> json) {
    return BudgetItem(
      id: json['id'] as String,
      budgetId: json['budget_id'] as String,
      description: json['description'] as String,
      position: (json['position'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  @override
  List<Object?> get props => [id, budgetId, description, position, createdAt];
}

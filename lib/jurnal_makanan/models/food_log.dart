class FoodLog {
  final int id;
  final String foodName;
  final int quantity;
  final String unit;           // "gr"
  final String unitDisplay;    // "Gram"
  final String status;         // "terbuang" / "terselamatkan"
  final String statusDisplay;  // "Terbuang" / "Terselamatkan"
  final String notes;
  final DateTime completedAt;
  final bool fromRescuePlan;

  FoodLog({
    required this.id,
    required this.foodName,
    required this.quantity,
    required this.unit,
    required this.unitDisplay,
    required this.status,
    required this.statusDisplay,
    required this.notes,
    required this.completedAt,
    required this.fromRescuePlan,
  });

  factory FoodLog.fromJson(Map<String, dynamic> json) => FoodLog(
        id: json['id'],
        foodName: json['food_name'] ?? '',
        quantity: json['quantity'] ?? 0,
        unit: json['unit'] ?? '',
        unitDisplay: json['unit_display'] ?? '',
        status: json['status'] ?? '',
        statusDisplay: json['status_display'] ?? '',
        notes: json['notes'] ?? '',
        completedAt: DateTime.parse(json['completed_at']),
        fromRescuePlan: json['from_rescue_plan'] ?? false,
      );

  bool get isSaved => status == 'terselamatkan';
}

class FoodLogSummary {
  final int savedCount;
  final int wastedCount;
  final int totalCount;
  final num savedPercentage;
  final num wastedPercentage;

  FoodLogSummary({
    required this.savedCount,
    required this.wastedCount,
    required this.totalCount,
    required this.savedPercentage,
    required this.wastedPercentage,
  });

  factory FoodLogSummary.fromJson(Map<String, dynamic> json) => FoodLogSummary(
        savedCount: json['saved_count'] ?? 0,
        wastedCount: json['wasted_count'] ?? 0,
        totalCount: json['total_count'] ?? 0,
        savedPercentage: json['saved_percentage'] ?? 0,
        wastedPercentage: json['wasted_percentage'] ?? 0,
      );
}
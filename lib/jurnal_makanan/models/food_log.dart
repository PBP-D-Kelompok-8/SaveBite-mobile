class FoodLog {
  final int id;
  final String foodName;
  final int quantity;
  final String unit; // "gr"
  final String unitDisplay; // "Gram"
  final String status; // "terbuang" / "terselamatkan"
  final String statusDisplay; // "Terbuang" / "Terselamatkan"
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

  factory FoodLog.fromJson(Map<String, dynamic> json) {
    final rawCompletedAt = json['completed_at'];
    final completedAt = rawCompletedAt is String
        ? DateTime.tryParse(rawCompletedAt)
        : null;
    if (completedAt == null) {
      throw const FormatException('Tanggal catatan makanan tidak valid.');
    }

    return FoodLog(
      id: _asInt(json['id']),
      foodName: json['food_name']?.toString() ?? '',
      quantity: _asInt(json['quantity']),
      unit: json['unit']?.toString() ?? '',
      unitDisplay: json['unit_display']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      statusDisplay: json['status_display']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
      completedAt: completedAt,
      fromRescuePlan: json['from_rescue_plan'] == true,
    );
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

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
    savedCount: _asInt(json['saved_count']),
    wastedCount: _asInt(json['wasted_count']),
    totalCount: _asInt(json['total_count']),
    savedPercentage: _asNum(json['saved_percentage']),
    wastedPercentage: _asNum(json['wasted_percentage']),
  );

  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static num _asNum(dynamic value) {
    if (value is num) return value;
    return num.tryParse(value?.toString() ?? '') ?? 0;
  }
}

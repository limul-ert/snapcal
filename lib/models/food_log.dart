class FoodLog {
  final String? id;
  final String userId;
  final DateTime logDate;
  final String foodName;
  final int? calories;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;
  final String? imageUrl;

  FoodLog({
    this.id,
    required this.userId,
    required this.logDate,
    required this.foodName,
    this.calories,
    this.proteinG,
    this.carbsG,
    this.fatG,
    this.imageUrl,
  });

  factory FoodLog.fromJson(Map<String, dynamic> json) => FoodLog(
        id: json['id'] as String?,
        userId: json['user_id'] as String,
        logDate: DateTime.parse(json['log_date'] as String),
        foodName: json['food_name'] as String,
        calories: json['calories'] as int?,
        proteinG: (json['protein_g'] as num?)?.toDouble(),
        carbsG: (json['carbs_g'] as num?)?.toDouble(),
        fatG: (json['fat_g'] as num?)?.toDouble(),
        imageUrl: json['image_url'] as String?,
      );

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'user_id': userId,
        'log_date': logDate.toIso8601String().split('T').first,
        'food_name': foodName,
        'calories': calories,
        'protein_g': proteinG,
        'carbs_g': carbsG,
        'fat_g': fatG,
        'image_url': imageUrl,
      };
}

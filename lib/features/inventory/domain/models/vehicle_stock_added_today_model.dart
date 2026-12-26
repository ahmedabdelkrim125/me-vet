class VehicleStockAddedTodayModel {
  final String productName;
  final String category;
  final double quantityAdded;
  final double currentQuantity;
  final DateTime addedAt;

  const VehicleStockAddedTodayModel({
    required this.productName,
    required this.category,
    required this.quantityAdded,
    required this.currentQuantity,
    required this.addedAt,
  });

  factory VehicleStockAddedTodayModel.fromMap(Map<String, dynamic> map) {
    return VehicleStockAddedTodayModel(
      productName: (map['product_name'] as String?) ?? '',
      category: (map['category'] as String?) ?? '',
      quantityAdded: (map['quantity_added'] as num?)?.toDouble() ?? 0,
      currentQuantity: (map['current_quantity'] as num?)?.toDouble() ?? 0,
      addedAt: map['added_at'] == null
          ? DateTime.now()
          : DateTime.parse(map['added_at'] as String).toLocal(),
    );
  }
}

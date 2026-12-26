import '../../data/datasources/vehicle_stock_remote_data_source.dart';
import '../../domain/models/delivery_vehicle_model.dart';
import '../../domain/models/stock_movement_model.dart';
import '../../domain/models/vehicle_stock_model.dart';
import '../../domain/models/vehicle_stock_added_today_model.dart';
import '../../domain/repositories/vehicle_stock_repository.dart';

class VehicleStockRepositoryImpl implements VehicleStockRepository {
  final VehicleStockRemoteDataSource remoteDataSource;

  const VehicleStockRepositoryImpl({
    required this.remoteDataSource,
  });

  @override
  Future<List<DeliveryVehicleModel>> getVehicles() async {
    final rows = await remoteDataSource.getVehicles();
    return rows.map(DeliveryVehicleModel.fromMap).toList();
  }

  @override
  Future<DeliveryVehicleModel> createVehicleForCurrentRep({
    required String plateNumber,
    required String driverName,
  }) async {
    final row = await remoteDataSource.createVehicleForCurrentRep(
      plateNumber: plateNumber,
      driverName: driverName,
    );
    return DeliveryVehicleModel.fromMap(row);
  }

  @override
  Future<List<VehicleStockModel>> getVehicleStock(String vehicleId) async {
    final rows = await remoteDataSource.getVehicleStock(vehicleId);
    return rows.map(VehicleStockModel.fromMap).toList();
  }

  @override
  Future<List<StockMovementModel>> getStockMovements({
    String? vehicleId,
  }) async {
    final rows = await remoteDataSource.getStockMovements(
      vehicleId: vehicleId,
    );
    return rows.map(StockMovementModel.fromMap).toList();
  }

  @override
  Future<void> loadToVehicle({
    required String vehicleId,
    required String productId,
    required double quantity,
    required int minThreshold,
    String? note,
  }) {
    return remoteDataSource.loadToVehicle(
      vehicleId: vehicleId,
      productId: productId,
      quantity: quantity,
      minThreshold: minThreshold,
      note: note,
    );
  }

  @override
  Future<void> deductFromVehicle({
    required String vehicleId,
    required String productId,
    required double quantity,
    required String referenceId,
    String? note,
  }) {
    return remoteDataSource.deductFromVehicle(
      vehicleId: vehicleId,
      productId: productId,
      quantity: quantity,
      referenceId: referenceId,
      note: note,
    );
  }

  @override
  Future<void> returnToWarehouse({
    required String vehicleId,
    required Map<String, double> quantities,
    String? note,
  }) {
    return remoteDataSource.returnToWarehouse(
      vehicleId: vehicleId,
      items: [
        for (final entry in quantities.entries)
          {'product_id': entry.key, 'quantity': entry.value},
      ],
      note: note,
    );
  }

  @override
  Future<void> returnToVehicle({
    required String vehicleId,
    required String productId,
    required double quantity,
    required String referenceId,
    String? note,
  }) {
    return remoteDataSource.returnToVehicle(
      vehicleId: vehicleId,
      productId: productId,
      quantity: quantity,
      referenceId: referenceId,
      note: note,
    );
  }

  @override
  Future<void> updateVehicleStockQuantity({
    required String vehicleId,
    required String productId,
    required double newQuantity,
    String? note,
  }) {
    return remoteDataSource.updateVehicleStockQuantity(
      vehicleId: vehicleId,
      productId: productId,
      newQuantity: newQuantity,
      note: note,
    );
  }

  @override
  Future<void> setVehicleMinThreshold({
    required String vehicleId,
    required String productId,
    required int minThreshold,
  }) {
    return remoteDataSource.setVehicleMinThreshold(
      vehicleId: vehicleId,
      productId: productId,
      minThreshold: minThreshold,
    );
  }

  @override
  Future<List<VehicleStockAddedTodayModel>>
      getVehicleStockAddedTodayShareReport(String vehicleId) async {
    final rows =
        await remoteDataSource.getVehicleStockAddedTodayShareReport(vehicleId);
    return rows.map(VehicleStockAddedTodayModel.fromMap).toList();
  }
}

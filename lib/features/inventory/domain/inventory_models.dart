class InsufficientStockException implements Exception {
  InsufficientStockException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PoItemInput {
  const PoItemInput({
    required this.inventoryItemId,
    required this.unitId,
    required this.orderedQtyScaled,
    required this.unitPricePaise,
  });

  final String inventoryItemId;
  final String unitId;
  final int orderedQtyScaled;
  final int unitPricePaise;
}

class GrnLineInput {
  const GrnLineInput({
    required this.poItemId,
    required this.deliveredQtyScaled,
    required this.acceptedQtyScaled,
    this.damagedQtyScaled = 0,
    this.rejectedQtyScaled = 0,
    required this.batchNumber,
    this.expiryDate,
  });

  final String poItemId;
  final int deliveredQtyScaled;
  final int acceptedQtyScaled;
  final int damagedQtyScaled;
  final int rejectedQtyScaled;
  final String batchNumber;
  final String? expiryDate;
}

class TransferReceiptLineInput {
  const TransferReceiptLineInput({
    required this.transferItemId,
    required this.sourceBatchId,
    required this.acceptedQtyScaled,
    this.damagedQtyScaled = 0,
    this.rejectedQtyScaled = 0,
  });

  final String transferItemId;
  final String sourceBatchId;
  final int acceptedQtyScaled;
  final int damagedQtyScaled;
  final int rejectedQtyScaled;
}

class InventoryItemView {
  const InventoryItemView({
    required this.id,
    required this.itemCode,
    required this.name,
    required this.categoryName,
    required this.unitCode,
    required this.locationName,
    required this.totalStockScaled,
    required this.reorderLevelScaled,
    required this.isLowStock,
    required this.isActive,
  });

  final String id;
  final String itemCode;
  final String name;
  final String categoryName;
  final String unitCode;
  final String locationName;
  final int totalStockScaled;
  final int reorderLevelScaled;
  final bool isLowStock;
  final bool isActive;
}

class InventoryBatchView {
  const InventoryBatchView({
    required this.id,
    required this.itemName,
    required this.locationName,
    required this.batchNumber,
    this.expiryDate,
    required this.batchStatus,
    required this.remainingQtyScaled,
    required this.unitCostPaise,
    this.parentBatchId,
  });

  final String id;
  final String itemName;
  final String locationName;
  final String batchNumber;
  final String? expiryDate;
  final String batchStatus;
  final int remainingQtyScaled;
  final int unitCostPaise;
  final String? parentBatchId;
}

class StockLedgerView {
  const StockLedgerView({
    required this.id,
    required this.itemName,
    required this.locationName,
    required this.movementType,
    required this.quantityDeltaScaled,
    required this.batchBalanceAfterScaled,
    required this.totalCostPaise,
    required this.sourceType,
    required this.createdAt,
  });

  final String id;
  final String itemName;
  final String locationName;
  final String movementType;
  final int quantityDeltaScaled;
  final int batchBalanceAfterScaled;
  final int totalCostPaise;
  final String sourceType;
  final DateTime createdAt;
}

class InventoryAlertView {
  const InventoryAlertView({
    required this.id,
    required this.alertType,
    required this.itemName,
    this.batchNumber,
    this.expiryDate,
    required this.isResolved,
  });

  final String id;
  final String alertType;
  final String itemName;
  final String? batchNumber;
  final String? expiryDate;
  final bool isResolved;
}

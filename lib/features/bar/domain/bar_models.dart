class BarSaleItemInput {
  const BarSaleItemInput({
    required this.barItemId,
    required this.quantityScaled,
    this.overridePricePaise,
  });

  final String barItemId;
  final int quantityScaled;
  final int? overridePricePaise;
}

class BarPaymentSplitInput {
  const BarPaymentSplitInput({
    required this.paymentMethodCode, // CASH | ONLINE
    required this.amountPaise,
    this.referenceNo,
  });

  final String paymentMethodCode;
  final int amountPaise;
  final String? referenceNo;
}

class BarItemView {
  const BarItemView({
    required this.id,
    required this.itemCode,
    required this.name,
    required this.categoryName,
    required this.inventoryItemId,
    required this.unitCode,
    required this.currentPricePaise,
    required this.barStoreStockScaled,
    required this.isReusableOnReversal,
    required this.isActive,
  });

  final String id;
  final String itemCode;
  final String name;
  final String categoryName;
  final String inventoryItemId;
  final String unitCode;
  final int currentPricePaise;
  final int barStoreStockScaled;
  final bool isReusableOnReversal;
  final bool isActive;
}

class BarSaleView {
  const BarSaleView({
    required this.id,
    required this.transactionNo,
    required this.saleType,
    this.memberId,
    this.memberName,
    this.customerName,
    required this.subtotalPaise,
    required this.discountPaise,
    required this.totalPaise,
    required this.directPaymentTargetPaise,
    required this.memberAccountPaise,
    required this.status,
    required this.saleDate,
    required this.soldAt,
  });

  final String id;
  final String transactionNo;
  final String saleType;
  final String? memberId;
  final String? memberName;
  final String? customerName;
  final int subtotalPaise;
  final int discountPaise;
  final int totalPaise;
  final int directPaymentTargetPaise;
  final int memberAccountPaise;
  final String status;
  final String saleDate;
  final DateTime soldAt;
}

class BarCashReconciliationView {
  const BarCashReconciliationView({
    required this.id,
    required this.reconciliationDate,
    required this.expectedCashPaise,
    required this.actualCashPaise,
    required this.variancePaise,
    this.discrepancyReason,
    required this.reconciledAt,
  });

  final String id;
  final String reconciliationDate;
  final int expectedCashPaise;
  final int actualCashPaise;
  final int variancePaise;
  final String? discrepancyReason;
  final DateTime reconciledAt;
}

class OperationalDashboardSummary {
  const OperationalDashboardSummary({
    required this.activeMembers,
    required this.inactiveMembers,
    required this.todayMemberAttendance,
    required this.todayGuestAttendance,
    required this.activeGuestVisits,
    required this.lowStockAlertCount,
    required this.pendingApprovalsCount,
    required this.todayBarSalesPaise,
    required this.monthlyBilledPaise,
    required this.monthlyCollectedPaise,
    required this.totalIncomePaise,
    required this.totalExpensesPaise,
    required this.outstandingReceivablesPaise,
    required this.supplierPayablesPaise,
    required this.currentPeriodMonth,
    required this.currentPeriodStatus,
    required this.computedAt,
  });

  final int activeMembers;
  final int inactiveMembers;
  final int todayMemberAttendance;
  final int todayGuestAttendance;
  final int activeGuestVisits;
  final int lowStockAlertCount;
  final int pendingApprovalsCount;
  final int todayBarSalesPaise;
  final int monthlyBilledPaise;
  final int monthlyCollectedPaise;
  final int totalIncomePaise;
  final int totalExpensesPaise;
  final int outstandingReceivablesPaise;
  final int supplierPayablesPaise;
  final String currentPeriodMonth;
  final String currentPeriodStatus;
  final DateTime computedAt;

  Map<String, Object?> toJson() => {
        'activeMembers': activeMembers,
        'inactiveMembers': inactiveMembers,
        'todayMemberAttendance': todayMemberAttendance,
        'todayGuestAttendance': todayGuestAttendance,
        'activeGuestVisits': activeGuestVisits,
        'lowStockAlertCount': lowStockAlertCount,
        'pendingApprovalsCount': pendingApprovalsCount,
        'todayBarSalesPaise': todayBarSalesPaise,
        'monthlyBilledPaise': monthlyBilledPaise,
        'monthlyCollectedPaise': monthlyCollectedPaise,
        'totalIncomePaise': totalIncomePaise,
        'totalExpensesPaise': totalExpensesPaise,
        'outstandingReceivablesPaise': outstandingReceivablesPaise,
        'supplierPayablesPaise': supplierPayablesPaise,
        'currentPeriodMonth': currentPeriodMonth,
        'currentPeriodStatus': currentPeriodStatus,
        'computedAt': computedAt.toUtc().toIso8601String(),
      };

  factory OperationalDashboardSummary.fromJson(Map<String, Object?> json) {
    return OperationalDashboardSummary(
      activeMembers: (json['activeMembers'] as num?)?.toInt() ?? 0,
      inactiveMembers: (json['inactiveMembers'] as num?)?.toInt() ?? 0,
      todayMemberAttendance:
          (json['todayMemberAttendance'] as num?)?.toInt() ?? 0,
      todayGuestAttendance:
          (json['todayGuestAttendance'] as num?)?.toInt() ?? 0,
      activeGuestVisits: (json['activeGuestVisits'] as num?)?.toInt() ?? 0,
      lowStockAlertCount: (json['lowStockAlertCount'] as num?)?.toInt() ?? 0,
      pendingApprovalsCount:
          (json['pendingApprovalsCount'] as num?)?.toInt() ?? 0,
      todayBarSalesPaise: (json['todayBarSalesPaise'] as num?)?.toInt() ?? 0,
      monthlyBilledPaise: (json['monthlyBilledPaise'] as num?)?.toInt() ?? 0,
      monthlyCollectedPaise:
          (json['monthlyCollectedPaise'] as num?)?.toInt() ?? 0,
      totalIncomePaise: (json['totalIncomePaise'] as num?)?.toInt() ?? 0,
      totalExpensesPaise: (json['totalExpensesPaise'] as num?)?.toInt() ?? 0,
      outstandingReceivablesPaise:
          (json['outstandingReceivablesPaise'] as num?)?.toInt() ?? 0,
      supplierPayablesPaise:
          (json['supplierPayablesPaise'] as num?)?.toInt() ?? 0,
      currentPeriodMonth: json['currentPeriodMonth'] as String? ?? '',
      currentPeriodStatus: json['currentPeriodStatus'] as String? ?? 'OPEN',
      computedAt: DateTime.tryParse(json['computedAt'] as String? ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}

class AttendanceReportRow {
  const AttendanceReportRow({
    required this.operationalDate,
    required this.mealTypeName,
    required this.memberCount,
    required this.guestCount,
    required this.memberChargesPaise,
    required this.guestChargesPaise,
  });

  final String operationalDate;
  final String mealTypeName;
  final int memberCount;
  final int guestCount;
  final int memberChargesPaise;
  final int guestChargesPaise;

  int get totalCount => memberCount + guestCount;
  int get totalChargesPaise => memberChargesPaise + guestChargesPaise;
}

class BillingCollectionReportRow {
  const BillingCollectionReportRow({
    required this.billNumber,
    required this.memberCode,
    required this.memberName,
    required this.periodMonth,
    required this.totalPayablePaise,
    required this.paidAmountPaise,
    required this.outstandingPaise,
    required this.status,
  });

  final String billNumber;
  final String memberCode;
  final String memberName;
  final String periodMonth;
  final int totalPayablePaise;
  final int paidAmountPaise;
  final int outstandingPaise;
  final String status;
}

class InventoryStockReportRow {
  const InventoryStockReportRow({
    required this.itemCode,
    required this.itemName,
    required this.categoryName,
    required this.unitCode,
    required this.currentQtyScaled,
    required this.reorderLevelScaled,
    required this.valuationPaise,
    required this.isLowStock,
  });

  final String itemCode;
  final String itemName;
  final String categoryName;
  final String unitCode;
  final int currentQtyScaled;
  final int reorderLevelScaled;
  final int valuationPaise;
  final bool isLowStock;
}

class BarSalesReportRow {
  const BarSalesReportRow({
    required this.saleNumber,
    required this.saleDate,
    required this.saleType,
    required this.memberName,
    required this.subtotalPaise,
    required this.discountPaise,
    required this.finalAmountPaise,
    required this.status,
  });

  final String saleNumber;
  final String saleDate;
  final String saleType;
  final String memberName;
  final int subtotalPaise;
  final int discountPaise;
  final int finalAmountPaise;
  final String status;
}

class ReportExportView {
  const ReportExportView({
    required this.id,
    required this.reportCode,
    required this.exportFormat,
    required this.filtersJson,
    required this.filePath,
    required this.exportedBy,
    required this.exportedByName,
    required this.exportedAt,
  });

  final String id;
  final String reportCode;
  final String exportFormat;
  final String filtersJson;
  final String filePath;
  final String exportedBy;
  final String exportedByName;
  final DateTime exportedAt;
}

class ReportExportPayload {
  const ReportExportPayload({
    required this.reportCode,
    required this.title,
    required this.subtitle,
    required this.headers,
    required this.rows,
    this.summaryPairs = const {},
  });

  final String reportCode;
  final String title;
  final String subtitle;
  final List<String> headers;
  final List<List<String>> rows;
  final Map<String, String> summaryPairs;
}

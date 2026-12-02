class MonthlyBillView {
  const MonthlyBillView({
    required this.id,
    required this.billNo,
    required this.periodMonth,
    required this.memberId,
    required this.memberCode,
    required this.memberName,
    required this.previousOutstandingPaise,
    required this.totalChargesPaise,
    required this.totalCreditsPaise,
    required this.netPayablePaise,
    required this.paidAmountPaise,
    required this.dueDate,
    required this.status,
  });

  final String id;
  final String billNo;
  final String periodMonth;
  final String memberId;
  final String memberCode;
  final String memberName;
  final int previousOutstandingPaise;
  final int totalChargesPaise;
  final int totalCreditsPaise;
  final int netPayablePaise;
  final int paidAmountPaise;
  final String dueDate;
  final String status;

  int get outstandingPaise =>
      (netPayablePaise - paidAmountPaise).clamp(0, netPayablePaise);
}

class MonthlyBillLineView {
  const MonthlyBillLineView({
    required this.id,
    required this.lineType,
    required this.description,
    required this.quantityScaled,
    required this.unitRatePaise,
    required this.amountPaise,
  });

  final String id;
  final String lineType;
  final String description;
  final int quantityScaled;
  final int unitRatePaise;
  final int amountPaise;
}

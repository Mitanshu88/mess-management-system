class PaymentLineInput {
  const PaymentLineInput({
    required this.paymentMethodCode, // CASH | ONLINE | BANK_TRANSFER | CHEQUE
    required this.amountPaise,
    this.referenceNo,
  });

  final String paymentMethodCode;
  final int amountPaise;
  final String? referenceNo;
}

class PaymentSummaryView {
  const PaymentSummaryView({
    required this.id,
    required this.receiptNo,
    required this.payerType,
    this.memberId,
    this.memberName,
    this.guestVisitId,
    required this.totalAmountPaise,
    required this.refundedAmountPaise,
    required this.paymentDate,
    required this.status,
    required this.printCount,
    required this.receivedAt,
  });

  final String id;
  final String receiptNo;
  final String payerType;
  final String? memberId;
  final String? memberName;
  final String? guestVisitId;
  final int totalAmountPaise;
  final int refundedAmountPaise;
  final String paymentDate;
  final String status;
  final int printCount;
  final DateTime receivedAt;

  int get refundableRemainingPaise => totalAmountPaise - refundedAmountPaise;
}

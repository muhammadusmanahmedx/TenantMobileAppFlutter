class Due {
  final String id;
  final String userId;
  final String personalId;
  final double amount;
  final DateTime dueDate;
  final double fine;
  final double discount;
  final bool isPaid;
  final DateTime? paidDate;
  final String description;

  Due({
    required this.id,
    required this.userId,
    required this.personalId,
    required this.amount,
    required this.dueDate,
    this.fine = 0.0,
    this.discount = 0.0,
    required this.isPaid,
    this.paidDate,
    required this.description,
  });

  factory Due.fromMap(Map<String, dynamic> data, String documentId) {
    return Due(
      id: documentId,
      userId: data['userId'] ?? '',
      personalId: data['personalId'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      dueDate: data['dueDate'] != null
          ? DateTime.parse(data['dueDate'])
          : DateTime.now(),
      fine: (data['fine'] ?? 0).toDouble(),
      discount: (data['discount'] ?? 0).toDouble(),
      isPaid: data['isPaid'] ?? false,
      paidDate: data['paidDate'] != null
          ? DateTime.parse(data['paidDate'])
          : null,
      description: data['description'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'personalId': personalId,
      'amount': amount,
      'dueDate': dueDate.toIso8601String(),
      'fine': fine,
      'discount': discount,
      'isPaid': isPaid,
      'paidDate': paidDate?.toIso8601String(),
      'description': description,
    };
  }

  double get totalAmount => amount + fine - discount;
}

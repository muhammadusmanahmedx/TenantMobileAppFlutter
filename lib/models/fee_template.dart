class FeeTemplate {
  final String id;
  final String name;
  final double amount;
  final String description;
  final String type; // 'monthly', 'semester', 'annual', 'one-time'
  final bool isActive;

  FeeTemplate({
    required this.id,
    required this.name,
    required this.amount,
    required this.description,
    required this.type,
    this.isActive = true,
  });

  factory FeeTemplate.fromMap(Map<String, dynamic> data, String documentId) {
    return FeeTemplate(
      id: documentId,
      name: data['name'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      description: data['description'] ?? '',
      type: data['type'] ?? 'monthly',
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'amount': amount,
      'description': description,
      'type': type,
      'isActive': isActive,
    };
  }
}

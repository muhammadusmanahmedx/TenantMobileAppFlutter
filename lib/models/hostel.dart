class Hostel {
  final String id;
  final String name;

  Hostel({required this.id, required this.name});

  factory Hostel.fromMap(Map<String, dynamic> data, String documentId) {
    return Hostel(
      id: documentId,
      name: data['name'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
    };
  }
}

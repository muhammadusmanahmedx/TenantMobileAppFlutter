class Room {
  final String id;
  final String? hostelId;
  final int seats;
  final bool isAvailable;
  final String? roomCode;

  Room({
    required this.id,
    this.hostelId,
    required this.seats,
    required this.isAvailable,
    this.roomCode,
  });

  factory Room.fromMap(Map<String, dynamic> data, String documentId) {
    return Room(
      id: documentId,
      hostelId: data['hostelId']?.toString(),
      seats: _parseSeatCount(data['seats']) ?? 0,
      isAvailable: _parseAvailability(data['isAvailable']),
      roomCode: data['roomid']?.toString() ?? data['room']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'hostelId': hostelId,
      'seats': seats,
      'isAvailable': isAvailable,
      if (roomCode != null) 'roomid': roomCode,
    };
  }

  static int? _parseSeatCount(dynamic rawSeatValue) {
    if (rawSeatValue is int) return rawSeatValue;
    if (rawSeatValue is num) return rawSeatValue.toInt();
    if (rawSeatValue is String) {
      return int.tryParse(rawSeatValue.trim());
    }
    return null;
  }

  static bool _parseAvailability(dynamic rawAvailability) {
    if (rawAvailability is bool) return rawAvailability;
    if (rawAvailability == null) return true;
    final normalized = rawAvailability.toString().toLowerCase();
    return !(normalized == 'false' || normalized == '0');
  }
}

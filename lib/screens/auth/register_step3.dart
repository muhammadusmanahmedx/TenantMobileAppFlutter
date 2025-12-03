import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/hostel.dart';
import '../../models/room.dart';

class RegisterStep3 extends StatefulWidget {
  final Function(String? hostelId, int? seatCount, String? roomId)?
  onSelectionChanged;
  final VoidCallback? onBack;
  final VoidCallback? onComplete;
  const RegisterStep3({
    Key? key,
    this.onSelectionChanged,
    this.onBack,
    this.onComplete,
  }) : super(key: key);

  @override
  State<RegisterStep3> createState() => _RegisterStep3State();
}

class _RegisterStep3State extends State<RegisterStep3> {
  String? _selectedHostelId;
  int? _selectedSeatCount;
  String? _selectedRoomId;
  List<Hostel> _hostels = [];
  List<int> _seatCounts = [];
  List<Room> _rooms = [];
  bool _loadingHostels = true;
  bool _loadingRooms = false;
  String? _fetchError;

  int? _parseSeatCount(dynamic rawSeatValue) {
    if (rawSeatValue is int) return rawSeatValue;
    if (rawSeatValue is num) return rawSeatValue.toInt();
    if (rawSeatValue is String) {
      return int.tryParse(rawSeatValue.trim());
    }
    return null;
  }

  bool _isRoomAvailable(dynamic rawAvailability) {
    if (rawAvailability is bool) return rawAvailability;
    if (rawAvailability == null) return true;
    final normalized = rawAvailability.toString().toLowerCase();
    return !(normalized == 'false' || normalized == '0');
  }

  bool _matchesSelectedHostel(dynamic docHostelId) {
    if (_selectedHostelId == null) return false;
    if (docHostelId == null) return true;
    return docHostelId.toString() == _selectedHostelId;
  }

  @override
  void initState() {
    super.initState();
    _fetchHostels();
  }

  Future<void> _fetchHostels() async {
    setState(() {
      _loadingHostels = true;
      _fetchError = null;
    });

    try {
      print('Fetching hostels from Firestore...');
      final snapshot = await FirebaseFirestore.instance
          .collection('hostels')
          .get()
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              throw Exception('Firestore connection timeout.');
            },
          );

      if (!mounted) return;

      final List<Hostel> fetchedHostels = [];
      for (var doc in snapshot.docs) {
        final data = doc.data();
        if (data.containsKey('name') && data['name'] != null) {
          fetchedHostels.add(Hostel.fromMap(data, doc.id));
        }
      }

      fetchedHostels.sort((a, b) => a.name.compareTo(b.name));

      setState(() {
        _hostels = fetchedHostels;
        _loadingHostels = false;
        _fetchError = _hostels.isEmpty ? 'No hostels available' : null;
      });
    } catch (e) {
      print('Error fetching hostels: $e');
      if (!mounted) return;
      setState(() {
        _loadingHostels = false;
        _fetchError = 'Cannot connect to database.';
      });
    }
  }

  Future<void> _fetchSeatCounts() async {
    if (_selectedHostelId == null) return;

    try {
      print('Fetching seat counts for hostel: $_selectedHostelId');
      final snapshot = await FirebaseFirestore.instance
          .collection('rooms')
          .get();

      if (!mounted) return;

      final Set<int> seatCountSet = {};
      for (var doc in snapshot.docs) {
        final data = doc.data();
        if (!_matchesSelectedHostel(data['hostelId'])) continue;

        final seatValue = _parseSeatCount(data['seats']);
        if (seatValue != null) {
          seatCountSet.add(seatValue);
        }
      }

      final sortedCounts = seatCountSet.toList()..sort();

      setState(() {
        _seatCounts = sortedCounts;
        if (!_seatCounts.contains(_selectedSeatCount)) {
          _selectedSeatCount = null;
          _selectedRoomId = null;
        }
      });
    } catch (e) {
      print('Error fetching seat counts: $e');
    }
  }

  Future<void> _fetchRooms() async {
    if (_selectedHostelId == null || _selectedSeatCount == null) return;

    setState(() {
      _loadingRooms = true;
    });

    try {
      print(
        'Fetching rooms for hostel: $_selectedHostelId, seats: $_selectedSeatCount',
      );
      final snapshot = await FirebaseFirestore.instance
          .collection('rooms')
          .get();

      if (!mounted) return;

      final List<Room> fetchedRooms = [];
      for (var doc in snapshot.docs) {
        final data = doc.data();
        if (!_matchesSelectedHostel(data['hostelId'])) continue;

        final seatNumber = _parseSeatCount(data['seats']);
        if (seatNumber == null || seatNumber != _selectedSeatCount) continue;

        if (!_isRoomAvailable(data['isAvailable'])) continue;

        fetchedRooms.add(Room.fromMap(data, doc.id));
      }

      setState(() {
        _rooms = fetchedRooms;
        _loadingRooms = false;
        if (!_rooms.any((r) => r.id == _selectedRoomId)) {
          _selectedRoomId = null;
        }
      });
    } catch (e) {
      print('Error fetching rooms: $e');
      if (!mounted) return;
      setState(() {
        _loadingRooms = false;
        _rooms = [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _loadingHostels
              ? const CircularProgressIndicator()
              : DropdownButtonFormField<String>(
                  value: _selectedHostelId,
                  items: [
                    const DropdownMenuItem<String>(
                      value: null,
                      child: Text(
                        'Select Hostel',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    ..._hostels.map(
                      (hostel) => DropdownMenuItem(
                        value: hostel.id,
                        child: Text(hostel.name),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedHostelId = value;
                      _selectedSeatCount = null;
                      _selectedRoomId = null;
                    });
                    _fetchSeatCounts();
                    if (widget.onSelectionChanged != null) {
                      widget.onSelectionChanged!(
                        _selectedHostelId,
                        _selectedSeatCount,
                        _selectedRoomId,
                      );
                    }
                  },
                  decoration: const InputDecoration(labelText: 'Hostel'),
                ),
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            value: _selectedSeatCount,
            items: [
              const DropdownMenuItem<int>(
                value: null,
                child: Text(
                  'Select No. of Seats',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              ..._seatCounts.map(
                (count) =>
                    DropdownMenuItem(value: count, child: Text('$count')),
              ),
            ],
            onChanged: (value) {
              setState(() {
                _selectedSeatCount = value;
                _selectedRoomId = null;
              });
              _fetchRooms();
              if (widget.onSelectionChanged != null) {
                widget.onSelectionChanged!(
                  _selectedHostelId,
                  _selectedSeatCount,
                  _selectedRoomId,
                );
              }
            },
            decoration: const InputDecoration(labelText: 'No. of Seats'),
          ),
          const SizedBox(height: 16),
          _loadingRooms
              ? const CircularProgressIndicator()
              : DropdownButtonFormField<String>(
                  value: _selectedRoomId,
                  items: [
                    const DropdownMenuItem<String>(
                      value: null,
                      child: Text(
                        'Select Room',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    ..._rooms.map(
                      (room) => DropdownMenuItem(
                        value: room.id,
                        child: Text(room.roomCode ?? room.id),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedRoomId = value;
                    });
                    if (widget.onSelectionChanged != null) {
                      widget.onSelectionChanged!(
                        _selectedHostelId,
                        _selectedSeatCount,
                        _selectedRoomId,
                      );
                    }
                  },
                  decoration: const InputDecoration(labelText: 'Room ID'),
                ),
          const SizedBox(height: 32),
          if (_fetchError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                _fetchError!,
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (widget.onBack != null)
                ElevatedButton(
                  onPressed: widget.onBack,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey[700],
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Back'),
                ),
              if (widget.onComplete != null)
                ElevatedButton(
                  onPressed:
                      _selectedHostelId != null && _selectedRoomId != null
                      ? widget.onComplete
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff5a7a8f),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Complete'),
                ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

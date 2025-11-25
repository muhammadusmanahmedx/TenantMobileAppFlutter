import 'package:cloud_firestore/cloud_firestore.dart';

/// Run this function once to populate the hostels collection in Firestore
Future<void> seedHostels() async {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  
  // List of hostels to add
  final List<Map<String, dynamic>> hostels = [
    {'name': 'Bread and Bed'},
    {'name': 'Punjab Boys Hostel'},
    {'name': 'Sunrise Hostel'},
    {'name': 'Green Valley Hostel'},
    {'name': 'Pearl Residence'},
    {'name': 'City Center Hostel'},
  ];

  try {
    // Check if hostels already exist
    final snapshot = await firestore.collection('hostels').get();
    
    if (snapshot.docs.isEmpty) {
      print('Seeding hostels...');
      
      // Add each hostel to Firestore
      for (var hostel in hostels) {
        await firestore.collection('hostels').add(hostel);
        print('Added hostel: ${hostel['name']}');
      }
      
      print('Successfully seeded ${hostels.length} hostels!');
    } else {
      print('Hostels collection already has ${snapshot.docs.length} documents.');
      print('Skipping seed operation.');
    }
  } catch (e) {
    print('Error seeding hostels: $e');
  }
}

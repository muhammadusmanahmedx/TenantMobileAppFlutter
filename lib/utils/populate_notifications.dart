// Quick script to populate notifications
// Run this once by adding it to your main() function or running in debug console

import 'package:tenantapp_flutter/services/demo_data_service.dart';

Future<void> populateNotifications() async {
  final service = DemoDataService();
  await service.createDemoNotifications();
  print('✅ Notifications populated successfully!');
}

// Add this line to your main() function after Firebase initialization:
// populateNotifications();

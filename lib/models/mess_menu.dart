class MessMenu {
  final String id;
  final String day;
  final String breakfast;
  final String lunch;
  final String dinner;
  final String breakfastTime;
  final String lunchTime;
  final String dinnerTime;
  final int dayOrder; // For sorting (1-7)

  MessMenu({
    required this.id,
    required this.day,
    required this.breakfast,
    required this.lunch,
    required this.dinner,
    this.breakfastTime = '8:00 AM - 9:00 AM',
    this.lunchTime = '12:30 PM - 2:00 PM',
    this.dinnerTime = '7:30 PM - 9:00 PM',
    required this.dayOrder,
  });

  factory MessMenu.fromMap(Map<String, dynamic> map, String id) {
    return MessMenu(
      id: id,
      day: map['day'] ?? '',
      breakfast: map['breakfast'] ?? '',
      lunch: map['lunch'] ?? '',
      dinner: map['dinner'] ?? '',
      breakfastTime: map['breakfastTime'] ?? '8:00 AM - 9:00 AM',
      lunchTime: map['lunchTime'] ?? '12:30 PM - 2:00 PM',
      dinnerTime: map['dinnerTime'] ?? '7:30 PM - 9:00 PM',
      dayOrder: map['dayOrder'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'day': day,
      'breakfast': breakfast,
      'lunch': lunch,
      'dinner': dinner,
      'breakfastTime': breakfastTime,
      'lunchTime': lunchTime,
      'dinnerTime': dinnerTime,
      'dayOrder': dayOrder,
    };
  }
}

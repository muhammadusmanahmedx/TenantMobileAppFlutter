import 'package:cloud_firestore/cloud_firestore.dart';

class MessReview {
  final String id;
  final String userId;
  final String userName;
  final String review;
  final DateTime createdAt;
  final String monthYear; // Format: "YYYY-MM"

  MessReview({
    required this.id,
    required this.userId,
    required this.userName,
    required this.review,
    required this.createdAt,
    required this.monthYear,
  });

  factory MessReview.fromMap(Map<String, dynamic> map, String id) {
    return MessReview(
      id: id,
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? '',
      review: map['review'] ?? '',
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      monthYear: map['monthYear'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'review': review,
      'createdAt': Timestamp.fromDate(createdAt),
      'monthYear': monthYear,
    };
  }
}

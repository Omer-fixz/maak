/// Review Model — plain Dart class (no Isar until generator is available)
class ReviewModel {
  String id;
  String bookingId;
  String reviewerId;
  String reviewedId;
  int rating; // 1 to 5
  String? comment;
  DateTime? createdAt;

  ReviewModel({
    this.id = '',
    this.bookingId = '',
    this.reviewerId = '',
    this.reviewedId = '',
    this.rating = 5,
    this.comment,
    this.createdAt,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      id: json['id'] ?? '',
      bookingId: json['booking_id'] ?? '',
      reviewerId: json['reviewer_id'] ?? '',
      reviewedId: json['reviewed_id'] ?? '',
      rating: json['rating'] ?? 5,
      comment: json['comment'],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'booking_id': bookingId,
        'reviewer_id': reviewerId,
        'reviewed_id': reviewedId,
        'rating': rating,
        'comment': comment,
        'created_at': createdAt?.toIso8601String(),
      };
}

class Review {
  const Review({
    required this.id,
    required this.dormId,
    required this.rating,
    required this.comment,
    required this.createdAt,
    required this.reviewerName,
    this.isMine = false,
  });

  final String id;
  final String dormId;
  final int rating; // 1 to 5
  final String comment;
  final DateTime createdAt;
  final String reviewerName; // first name only
  final bool isMine;
}
class Review {
  final String id;
  final String authorName;
  final String authorInitials;
  final int rating;
  final String text;
  final DateTime placedAt;
  final String productName;
  final String? reply;

  const Review({
    required this.id,
    required this.authorName,
    required this.authorInitials,
    required this.rating,
    required this.text,
    required this.placedAt,
    required this.productName,
    this.reply,
  });

  bool get isAnswered => reply != null && reply!.trim().isNotEmpty;
}

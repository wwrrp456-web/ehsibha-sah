import 'package:flutter/foundation.dart';

/// حالة درس واحد في المراجعة المتباعدة (Spaced Repetition).
@immutable
class ReviewItem {
  const ReviewItem({required this.stage, required this.due, this.lastReviewed, this.lapses = 0, this.reviews = 0});

  /// المرحلة: 0 ← بعد يوم، 1 ← 3 أيام، 2 ← أسبوع، 3 فأعلى ← شهر.
  final int stage;

  /// يوم المراجعة الجاية "yyyy-MM-dd".
  final String due;
  final String? lastReviewed;

  /// كم مرة غلط فيه ورجع لورا.
  final int lapses;

  /// كم مرة راجعه (لتدوير الأسئلة).
  final int reviews;

  Map<String, dynamic> toJson() => {
        'stage': stage,
        'due': due,
        'last': lastReviewed,
        'lapses': lapses,
        'reviews': reviews,
      };

  factory ReviewItem.fromJson(Map<String, dynamic> j) => ReviewItem(
        stage: j['stage'] as int,
        due: j['due'] as String,
        lastReviewed: j['last'] as String?,
        lapses: (j['lapses'] as int?) ?? 0,
        reviews: (j['reviews'] as int?) ?? 0,
      );

  @override
  bool operator ==(Object other) =>
      other is ReviewItem &&
      other.stage == stage &&
      other.due == due &&
      other.lastReviewed == lastReviewed &&
      other.lapses == lapses &&
      other.reviews == reviews;

  @override
  int get hashCode => Object.hash(stage, due, lastReviewed, lapses, reviews);
}

import 'dart:convert';
import 'dart:typed_data';

enum ReviewMediaType { image, video }

class ReviewMediaItem {
  final String id;
  final ReviewMediaType type;
  final String source;
  final double? durationSeconds;
  final String? mimeType;
  final String? base64Data;

  const ReviewMediaItem({
    required this.id,
    required this.type,
    required this.source,
    this.durationSeconds,
    this.mimeType,
    this.base64Data,
  });

  bool get isVideo => type == ReviewMediaType.video;

  Uint8List? get memoryBytes {
    if (base64Data == null || base64Data!.isEmpty) return null;
    try {
      return base64Decode(base64Data!);
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type == ReviewMediaType.video ? 'video' : 'image',
        'url': source,
        if (durationSeconds != null) 'durationSeconds': durationSeconds,
        if (mimeType != null) 'mimeType': mimeType,
        if (base64Data != null) 'base64Data': base64Data,
      };

  factory ReviewMediaItem.fromJson(Map<String, dynamic> json) {
    final typeRaw = (json['type'] ?? 'image').toString();
    return ReviewMediaItem(
      id: (json['id'] ?? json['url'] ?? '').toString(),
      type: typeRaw == 'video' ? ReviewMediaType.video : ReviewMediaType.image,
      source: (json['url'] ?? json['source'] ?? '').toString(),
      durationSeconds: (json['durationSeconds'] as num?)?.toDouble(),
      mimeType: json['mimeType']?.toString(),
      base64Data: json['base64Data']?.toString(),
    );
  }
}

class ProductReview {
  final String id;
  final String productId;
  final String authorName;
  final int rating;
  final String comment;
  final bool verifiedPurchase;
  final List<ReviewMediaItem> media;
  final DateTime createdAt;

  const ProductReview({
    required this.id,
    required this.productId,
    required this.authorName,
    required this.rating,
    required this.comment,
    this.verifiedPurchase = true,
    this.media = const [],
    required this.createdAt,
  });

  bool get hasMedia => media.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'productId': productId,
        'authorName': authorName,
        'rating': rating,
        'comment': comment,
        'verifiedPurchase': verifiedPurchase,
        'media': media.map((m) => m.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory ProductReview.fromJson(Map<String, dynamic> json) {
    final rawMedia = json['media'] as List<dynamic>? ?? const [];
    return ProductReview(
      id: json['id'].toString(),
      productId: json['productId'].toString(),
      authorName: (json['authorName'] ?? 'Customer').toString(),
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      comment: (json['comment'] ?? '').toString(),
      verifiedPurchase: json['verifiedPurchase'] != false,
      media: rawMedia
          .map((e) => ReviewMediaItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

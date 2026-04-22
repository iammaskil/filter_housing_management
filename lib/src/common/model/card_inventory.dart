import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents the access-card inventory for one estate.
/// Stored at Firestore path: card_inventory/{estateId}
class CardInventory {
  final String estateId;

  /// Total cards announced in this batch.
  final int totalCards;

  /// Cards still available to be reserved. Decremented atomically on each request.
  final int availableCards;

  /// Whether the estate is currently accepting new card requests.
  /// Automatically set to false when availableCards hits 0 (by Cloud Function).
  final bool isActive;

  /// Card fee in NGN (e.g. 5000 = ₦5,000).
  final int cardPrice;

  /// Message shown to residents when the announcement is made.
  final String announcementMessage;

  final DateTime? announcedAt;
  final String? announcedByUid;

  const CardInventory({
    required this.estateId,
    required this.totalCards,
    required this.availableCards,
    required this.isActive,
    required this.cardPrice,
    required this.announcementMessage,
    this.announcedAt,
    this.announcedByUid,
  });

  bool get isSoldOut => availableCards <= 0;
  int get consumed => totalCards - availableCards;

  static const empty = CardInventory(
    estateId: '',
    totalCards: 0,
    availableCards: 0,
    isActive: false,
    cardPrice: 5000,
    announcementMessage: '',
  );

  CardInventory copyWith({
    int? totalCards,
    int? availableCards,
    bool? isActive,
    int? cardPrice,
    String? announcementMessage,
    DateTime? announcedAt,
    String? announcedByUid,
  }) {
    return CardInventory(
      estateId: estateId,
      totalCards: totalCards ?? this.totalCards,
      availableCards: availableCards ?? this.availableCards,
      isActive: isActive ?? this.isActive,
      cardPrice: cardPrice ?? this.cardPrice,
      announcementMessage: announcementMessage ?? this.announcementMessage,
      announcedAt: announcedAt ?? this.announcedAt,
      announcedByUid: announcedByUid ?? this.announcedByUid,
    );
  }

  Map<String, dynamic> toMap() => {
        'estate_id': estateId,
        'total_cards': totalCards,
        'available_cards': availableCards,
        'is_active': isActive,
        'card_price': cardPrice,
        'announcement_message': announcementMessage,
        'announced_at':
            announcedAt != null ? Timestamp.fromDate(announcedAt!) : null,
        'announced_by_uid': announcedByUid,
      };

  factory CardInventory.fromMap(Map<String, dynamic> map) => CardInventory(
        estateId: map['estate_id'] as String? ?? '',
        totalCards: map['total_cards'] as int? ?? 0,
        availableCards: map['available_cards'] as int? ?? 0,
        isActive: map['is_active'] as bool? ?? false,
        cardPrice: map['card_price'] as int? ?? 5000,
        announcementMessage: map['announcement_message'] as String? ?? '',
        announcedAt: map['announced_at'] != null
            ? (map['announced_at'] as Timestamp).toDate()
            : null,
        announcedByUid: map['announced_by_uid'] as String?,
      );
}

/// A resident's soft-request when no cards are available.
/// Stored at: card_waitlist/{estateId_residentId}
class CardWaitlistEntry {
  final String id;
  final String estateId;
  final String residentId;
  final String residentName;
  final int cardsNeeded;
  final DateTime createdAt;

  const CardWaitlistEntry({
    required this.id,
    required this.estateId,
    required this.residentId,
    required this.residentName,
    required this.cardsNeeded,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'estate_id': estateId,
        'resident_id': residentId,
        'resident_name': residentName,
        'cards_needed': cardsNeeded,
        'created_at': Timestamp.fromDate(createdAt),
      };

  factory CardWaitlistEntry.fromMap(Map<String, dynamic> map) =>
      CardWaitlistEntry(
        id: map['id'] as String,
        estateId: map['estate_id'] as String,
        residentId: map['resident_id'] as String,
        residentName: map['resident_name'] as String,
        cardsNeeded: map['cards_needed'] as int? ?? 1,
        createdAt: map['created_at'] != null
            ? (map['created_at'] as Timestamp).toDate()
            : DateTime.now(),
      );
}

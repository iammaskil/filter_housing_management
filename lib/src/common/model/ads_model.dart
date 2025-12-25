// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';


class AdsModel {
  final String adId;
  final String imageUrl;
  final List<String> estateIds;

  final String adLink;
  AdsModel({
    required this.imageUrl,
    required this.adId,
    required this.estateIds,
    required this.adLink,
  });

  AdsModel copyWith({
    String? imageUrl,
    String? adId,
    List<String>? estateIds,
    String? adLink,
  }) {
    return AdsModel(
      adId: adId ?? this.adId,
      imageUrl: imageUrl ?? this.imageUrl,
      estateIds: estateIds ?? this.estateIds,
      adLink: adLink ?? this.adLink,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'imageUrl': imageUrl,
      'estate_ids': estateIds,
      'ad_link': adLink,
      'ad_id': adId
    };
  }

  factory AdsModel.fromMap(Map<String, dynamic> map) {
    return AdsModel(
        imageUrl: map['imageUrl'] as String,
        estateIds: List<String>.from((map['estate_ids'])),
        adLink: map['ad_link'] as String,
        adId: map['ad_id'] as String);
  }

  String toJson() => json.encode(toMap());

  factory AdsModel.fromJson(String source) =>
      AdsModel.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'AddModel(imageUrl: $imageUrl, estate_ids: $estateIds, add_link: $adLink)';
  }
}

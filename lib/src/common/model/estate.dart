// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

class Estate {
  String name;
  String phoneNumber;
  String imageUrl;
  String estateId;
  bool activated;
  String location;
  String password;
  Estate({
    required this.name,
    required this.activated,
    required this.phoneNumber,
    required this.imageUrl,
    required this.estateId,
    required this.location,
    required this.password,
  });

  Estate copyWith({
    String? name,
    String? phoneNumber,
    String? imageUrl,
    String? estateId,
    String? location,
    String? password,
    bool? activated,
  }) {
    return Estate(
        activated: activated ?? this.activated,
        name: name ?? this.name,
        phoneNumber: phoneNumber ?? this.phoneNumber,
        imageUrl: imageUrl ?? this.imageUrl,
        estateId: estateId ?? this.estateId,
        location: location ?? this.location,
        password: password ?? this.password);
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'activated': activated,
      'name': name,
      'phone_number': phoneNumber,
      'image_url': imageUrl,
      'estate_id': estateId,
      'location': location,
      'password': password
    };
  }

  factory Estate.fromMap(Map<String, dynamic> map) {
    return Estate(
        activated: map['activated'] as bool,
        name: map['name'] as String,
        phoneNumber: map['phone_number'] as String,
        imageUrl: map['image_url'] as String,
        estateId: map['estate_id'] as String,
        location: map['location'] as String,
        password: map['password'] as String);
  }

  String toJson() => json.encode(toMap());

  factory Estate.fromJson(String source) =>
      Estate.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'Estate(name: $name, phone_number: $phoneNumber, imageUrl: $imageUrl, estateId: $estateId, location: $location, password: $password )';
  }

  @override
  bool operator ==(covariant Estate other) {
    if (identical(this, other)) return true;

    return other.name == name &&
        other.phoneNumber == phoneNumber &&
        other.imageUrl == imageUrl &&
        other.estateId == estateId &&
        other.location == location &&
        other.password == password;
  }

  @override
  int get hashCode {
    return name.hashCode ^
        phoneNumber.hashCode ^
        imageUrl.hashCode ^
        estateId.hashCode ^
        location.hashCode;
  }
}

// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'features.dart';

class Estate {
  String name;
  String phoneNumber;
  String imageUrl;
  String estateId;
  bool activated;
  String location;
  String password;
  String? email;
  Features features;

  Estate({
    required this.name,
    required this.activated,
    required this.phoneNumber,
    required this.imageUrl,
    required this.estateId,
    required this.location,
    required this.password,
    this.email,
    required this.features,
  });

  Estate copyWith({
    String? name,
    String? phoneNumber,
    String? imageUrl,
    String? estateId,
    String? location,
    String? password,
    bool? activated,
    String? email,
    Features? features,
  }) {
    return Estate(
        activated: activated ?? this.activated,
        name: name ?? this.name,
        phoneNumber: phoneNumber ?? this.phoneNumber,
        imageUrl: imageUrl ?? this.imageUrl,
        estateId: estateId ?? this.estateId,
        location: location ?? this.location,
        password: password ?? this.password,
        email: email ?? this.email,
        features: features ?? this.features);
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'activated': activated,
      'name': name,
      'phone_number': phoneNumber,
      'image_url': imageUrl,
      'estate_id': estateId,
      'location': location,
      'password': password,
      'features': features.toMap(),
    };

    if (email != null && email!.isNotEmpty) {
      map['email'] = email;
    }

    return map;
  }

  factory Estate.fromMap(Map<String, dynamic> map) {
    return Estate(
        activated: map['activated'] as bool,
        name: map['name'] as String,
        phoneNumber: map['phone_number'] as String,
        imageUrl: map['image_url'] as String,
        estateId: map['estate_id'] as String,
        location: map['location'] as String,
        password: map['password'] as String,
        email: map.containsKey('email') && map['email'] != null
            ? map['email'] as String
            : null,
        features: map.containsKey('features') && map['features'] != null
            ? Features.fromMap(map['features'] as Map<String, dynamic>)
            : Features.basePlan());
  }

  String toJson() => json.encode(toMap());

  factory Estate.fromJson(String source) =>
      Estate.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'Estate(name: $name, phone_number: $phoneNumber, imageUrl: $imageUrl, estateId: $estateId, location: $location, password: $password, email: $email, features: $features)';
  }

  @override
  bool operator ==(covariant Estate other) {
    if (identical(this, other)) return true;

    return other.name == name &&
        other.phoneNumber == phoneNumber &&
        other.imageUrl == imageUrl &&
        other.estateId == estateId &&
        other.location == location &&
        other.password == password &&
        other.email == email &&
        other.features == features;
  }

  @override
  int get hashCode {
    return name.hashCode ^
        (email?.hashCode ?? 0) ^
        features.hashCode ^
        imageUrl.hashCode ^
        estateId.hashCode ^
        location.hashCode ^
        password.hashCode ^
        email.hashCode;
  }
}

// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'features.dart';

class UserType {
  static const String security = "security";
  static const String user = "user";
  static const String manager = "manager";
}


class EstateUser {
  final String uid;
  final String phoneNumber;
  final String name;
  final String estateId;
  final String userType;
  final String imageUrl;
  final String address;
  final String password;
  final String? email;
  final String? houseNumber;
  final String? blockOrStreetName;
  final Features? features;
  final List<String>? tokens;
  EstateUser(
      {required this.uid,
      required this.phoneNumber,
      required this.name,
      required this.estateId,
      required this.userType,
      required this.imageUrl,
      required this.address,
      required this.password,
      this.email,
      this.houseNumber,
      this.blockOrStreetName,
      this.features,
      this.tokens});

  EstateUser copyWith({
    String? uid,
    String? phoneNumber,
    String? name,
    String? estateId,
    String? userType,
    String? imageUrl,
    String? address,
    String? password,
    String? email,
    String? houseNumber,
    String? blockOrStreetName,
    Features? features,
    List<String>? tokens,
  }) {
    return EstateUser(
        uid: uid ?? this.uid,
        phoneNumber: phoneNumber ?? this.phoneNumber,
        name: name ?? this.name,
        estateId: estateId ?? this.estateId,
        userType: userType ?? this.userType,
        imageUrl: imageUrl ?? this.imageUrl,
        address: address ?? this.address,
        password: password ?? this.password,
        email: email ?? this.email,
        houseNumber: houseNumber ?? this.houseNumber,
        blockOrStreetName: blockOrStreetName ?? this.blockOrStreetName,
        features: features ?? this.features,
        tokens: tokens ?? this.tokens);
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'uid': uid,
      'user_type': userType,
      'phone_number': phoneNumber,
      'estate_id': estateId,
      'password': password,
      'img_url': imageUrl,
      'name': name,
      'address': address,
      'email': email,
      'house_number': houseNumber,
      'block_or_street_name': blockOrStreetName,
      'features': features?.toMap() ?? Features.basePlan().toMap(),
      'tokens': tokens,
    };
  }

  factory EstateUser.fromMap(Map<String, dynamic> map) {
    return EstateUser(
      uid: map['uid'] as String,
      userType: map['user_type'] as String,
      password: map['password'],
      phoneNumber: map['phone_number'] as String,
      estateId: map['estate_id'] as String,
      imageUrl: map['img_url'] as String,
      name: map['name'] as String,
      address: map['address'] as String,
      email: map['email'],
      houseNumber: map['house_number'],
      blockOrStreetName: map['block_or_street_name'],
      features: map.containsKey('features') && map['features'] != null
          ? Features.fromMap(map['features'] as Map<String, dynamic>)
          : Features.basePlan(),
      tokens: map.containsKey('tokens') ? List<String>.from(map['tokens']) : null,
    );
  }

  String toJson() => json.encode(toMap());

  factory EstateUser.fromJson(String source) =>
      EstateUser.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'EstateUser(uid: $uid, phoneNumber: $phoneNumber, name: $name, estateId: $estateId, userType: $userType, imageUrl: $imageUrl, address: $address, password: $password, email: $email, houseNumber: $houseNumber, blockOrStreetName: $blockOrStreetName, features: $features, tokens: $tokens)';
  }

  @override
  bool operator ==(covariant EstateUser other) {
    if (identical(this, other)) return true;

    return other.uid == uid &&
        other.phoneNumber == phoneNumber &&
        other.name == name &&
        other.estateId == estateId &&
        other.userType == userType &&
        other.imageUrl == imageUrl &&
        other.address == address &&
        other.password == password &&
        other.email == email &&
        other.houseNumber == houseNumber &&
        other.blockOrStreetName == blockOrStreetName &&
        other.features == features &&
        other.tokens == tokens;
  }

  @override
  int get hashCode {
    return uid.hashCode ^
        phoneNumber.hashCode ^
        name.hashCode ^
        estateId.hashCode ^
        userType.hashCode ^
        imageUrl.hashCode ^
        address.hashCode ^
        password.hashCode ^
        email.hashCode ^
        houseNumber.hashCode ^
        blockOrStreetName.hashCode ^
        features.hashCode ^
        tokens.hashCode;
  }
}

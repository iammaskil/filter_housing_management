// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

class PanicModel {
  final String uid;
  final String residentName;
  final String address;
  final String phoneNumber;
  final String estateId;
  final String? deviceId;
  PanicModel({
    required this.uid,
    required this.residentName,
    required this.address,
    required this.phoneNumber,
    required this.estateId,
    this.deviceId,
  });

  PanicModel copyWith({
    String? uid,
    String? estateId,
    String? residentName,
    String? address,
    String? phoneNumber,
    String? deviceId,
    String? estateName,
  }) {
    return PanicModel(
      uid: uid ?? this.uid,
      residentName: residentName ?? this.residentName,
      address: address ?? this.address,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      deviceId: deviceId ?? this.deviceId,
      estateId: estateId ?? this.estateId,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'uid': uid,
      'residentName': residentName,
      'address': address,
      'phoneNumber': phoneNumber,
      'deviceId': deviceId,
      'estateId': estateId,
    };
  }

  factory PanicModel.fromMap(Map<String, dynamic> map) {
    return PanicModel(
      uid: map['uid'] as String,
      residentName: map['residentName'] as String,
      address: map['address'] as String,
      phoneNumber: map['phoneNumber'] as String,
      deviceId: map['deviceId'] != null ? map['deviceId'] as String : null,
      estateId: map['estateId'] as String,
    );
  }

  String toJson() => json.encode(toMap());

  factory PanicModel.fromJson(String source) =>
      PanicModel.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'PanicModel(uid: $uid, residentName: $residentName, address: $address, phoneNumber: $phoneNumber, deviceId: $deviceId, estateId: $estateId)';
  }

  @override
  bool operator ==(covariant PanicModel other) {
    if (identical(this, other)) return true;

    return other.uid == uid &&
        other.residentName == residentName &&
        other.address == address &&
        other.phoneNumber == phoneNumber &&
        other.deviceId == deviceId &&
        other.estateId == estateId;
  }

  @override
  int get hashCode {
    return uid.hashCode ^
        residentName.hashCode ^
        address.hashCode ^
        phoneNumber.hashCode ^
        deviceId.hashCode ^
        estateId.hashCode;
  }
}

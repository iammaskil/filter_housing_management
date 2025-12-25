// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

class TokenModel {
  final String uid;
  final String tokenId;
  final String token;
  TokenModel({
    required this.uid,
    required this.tokenId,
    required this.token,
  });

  TokenModel copyWith({
    String? uid,
    String? tokenId,
    String? token,
  }) {
    return TokenModel(
      uid: uid ?? this.uid,
      tokenId: tokenId ?? this.tokenId,
      token: token ?? this.token,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'uid': uid,
      'token_id': tokenId,
      'token': token,
    };
  }

  factory TokenModel.fromMap(Map<String, dynamic> map) {
    return TokenModel(
      uid: map['uid'] as String,
      tokenId: map['token_id'] as String,
      token: map['token'] as String,
    );
  }

  String toJson() => json.encode(toMap());

  factory TokenModel.fromJson(String source) =>
      TokenModel.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() => 'TokenModel(uid: $uid, tokenId: $tokenId, token: $token)';

  @override
  bool operator ==(covariant TokenModel other) {
    if (identical(this, other)) return true;
  
    return 
      other.uid == uid &&
      other.tokenId == tokenId &&
      other.token == token;
  }

  @override
  int get hashCode => uid.hashCode ^ tokenId.hashCode ^ token.hashCode;
}

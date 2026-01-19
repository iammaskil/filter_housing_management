// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

class TokenModel {
  final String uid;
  final String tokenId;
  final String token;
  final String? accountType;
  TokenModel({
    required this.uid,
    required this.tokenId,
    required this.token,
    this.accountType = 'resident',
  });

  TokenModel copyWith({
    String? uid,
    String? tokenId,
    String? token,
    String? accountType,
  }) {
    return TokenModel(
      uid: uid ?? this.uid,
      tokenId: tokenId ?? this.tokenId,
      token: token ?? this.token,
      accountType: accountType ?? this.accountType,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'uid': uid,
      'token_id': tokenId,
      'token': token,
      'account_type': accountType,
    };
  }

  factory TokenModel.fromMap(Map<String, dynamic> map) {
    return TokenModel(
      uid: map['uid'] as String,
      tokenId: map['token_id'] as String,
      token: map['token'] as String,
      accountType: map['account_type'] != null
          ? map['account_type'] as String
          : null,
    );
  }

  String toJson() => json.encode(toMap());

  factory TokenModel.fromJson(String source) =>
      TokenModel.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() => 'TokenModel(uid: $uid, tokenId: $tokenId, token: $token, accountType: $accountType)';

  @override
  bool operator ==(covariant TokenModel other) {
    if (identical(this, other)) return true;
  
    return 
      other.uid == uid &&
      other.tokenId == tokenId &&
      other.token == token &&
      other.accountType == accountType; 
  }

  @override
  int get hashCode => uid.hashCode ^ tokenId.hashCode ^ token.hashCode ^ accountType.hashCode;
}

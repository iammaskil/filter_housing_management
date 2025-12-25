import 'package:filter_housing_management_app/src/modules/token/repository/token_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final tokenControllerProvider = Provider((ref) {
  final repository = ref.read(tokenRepositoryProvider);
  return TokenController(repository);
});

class TokenController {
  final TokenRepository _repository;

  TokenController(this._repository);

  Future<void> addTokenIfNotExists(
          {required String uid, required String fcmToken}) async =>
      _repository.addTokenIfNotExists(uid, fcmToken);

  Future<void> removeToken({required String uid}) async =>
      _repository.removeToken(uid);
}

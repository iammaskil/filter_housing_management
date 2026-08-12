import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/terms/repository/terms_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final termsControllerProvider = StateNotifierProvider<TermsController, bool>((ref) {
  return TermsController(ref);
});

class TermsController extends StateNotifier<bool> {
  final Ref _ref;
  TermsController(this._ref) : super(false);

  Future<bool> acceptTerms() async {
    final user = _ref.read(userProvider).user.value;
    if (user == null) return false;

    state = true; // Loading
    final repo = _ref.read(termsRepositoryProvider);
    final result = await repo.acceptTerms(
      estateId: user.estateId,
      userId: user.uid,
      userName: user.name,
      userType: user.userType,
    );

    return result.fold(
      (_) async {
        // Refresh user provider so app updates state
        await _ref.read(userProvider.notifier).getUser();
        state = false;
        return true;
      },
      (failure) {
        state = false;
        return false;
      },
    );
  }
}

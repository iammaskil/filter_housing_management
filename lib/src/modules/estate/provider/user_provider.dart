import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/model/features.dart';
import 'package:filter_housing_management_app/src/modules/estate/repository/features_repository.dart';
import 'package:filter_housing_management_app/src/modules/estate/state/user_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../common/providers.dart';
import '../../../utils/utils.dart' as reader;

final userProvider = StateNotifierProvider<UserProvider, UserState>(
  (ref) {
    return UserProvider(ref.read, ref)..getUser();
  },
);

class UserProvider extends StateNotifier<UserState> {
  UserProvider(this._reader, this._ref)
      : super(
          UserState(const AsyncLoading(), UserLoadingState.idle),
        );
  final reader.Reader _reader;
  final Ref _ref;
  FirebaseFirestore get _db => _reader(Dependency.database);

  Stream<QuerySnapshot> get usersStream => _db.collection('users').snapshots();
  Stream<QuerySnapshot> get estateStream =>
      _db.collection('estate').snapshots();

  Future<String> getUserID() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    final estateId = prefs.getString('user_id');

    return estateId!;
  }

  Future<void> getUser() async {
    state = UserState(const AsyncLoading(), UserLoadingState.loading);
    try {
      final docList = await _db
          .collection('users')
          .where('user_type', isEqualTo: 'user')
          .get();

      String userId = await getUserID();

      final userList = docList.docs
          .map((estate) => EstateUser.fromMap(estate.data()))
          .toList();
      EstateUser user = userList.firstWhere(
        (element) => element.uid == userId,
      );

      state = UserState(AsyncData(user), UserLoadingState.idle);

      // Start watching the estate's features for real-time updates
      watchEstateFeatures(user.estateId);
    } catch (e) {
      print(e);
      state = UserState(
        AsyncError(e, StackTrace.current),
        UserLoadingState.idle,
      );
    }
  }

  void updateUservalue(EstateUser user) {
    state = UserState(
      AsyncValue.data(user),
      UserLoadingState.idle,
    );
  }

  /// Watches the estate's features and updates the user's features in real-time
  /// Call this method after the user is loaded to start listening for feature changes
  void watchEstateFeatures(String estateId) {
    final featuresRepository = _ref.read(featuresRepositoryProvider);

    featuresRepository.watchEstateFeatures(estateId).listen((updatedFeatures) {
      // Update the user's features with the estate's current features
      final currentUserData = state.user;
      if (currentUserData is AsyncData<EstateUser>) {
        final currentUser = currentUserData.value;
        final updatedUser = currentUser.copyWith(features: updatedFeatures);
        updateUservalue(updatedUser);
      }
    }, onError: (error) {
      print('Error watching estate features: $error');
    });
  }
}

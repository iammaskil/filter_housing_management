// ignore_for_file: avoid_print
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/modules/estate/repository/features_repository.dart';
import 'package:filter_housing_management_app/src/modules/estate/state/user_state.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
  StreamSubscription<DocumentSnapshot>? _userSubscription;
  StreamSubscription? _featureSubscription;

  FirebaseFirestore get _db => _reader(Dependency.database);

  Stream<QuerySnapshot> get usersStream => _db.collection(FP.usersGlobal).snapshots();
  Stream<QuerySnapshot> get estateStream =>
      _db.collection(FP.estatesRoot).snapshots();

  Future<({String userId, String estateId})> _getStoredIds() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final userId  = prefs.getString('user_id');
    final estateId = prefs.getString('estate_id');
    if (userId == null || estateId == null) {
      throw Exception('User session not found. Please log in again.');
    }
    return (userId: userId, estateId: estateId);
  }

  Future<void> getUser() async {
    if (!mounted) return;
    state = UserState(const AsyncLoading(), UserLoadingState.loading);
    try {
      final ids = await _getStoredIds();

      _userSubscription?.cancel();
      _userSubscription = _db
          .collection(FP.users(ids.estateId))
          .doc(ids.userId)
          .snapshots()
          .listen((doc) async {
        if (!doc.exists || doc.data() == null) {
          if (state.user is AsyncLoading) {
            state = UserState(
              AsyncError('User not found in estate roster', StackTrace.current),
              UserLoadingState.idle,
            );
          }
          return;
        }
        
        final EstateUser user = EstateUser.fromMap(doc.data()!);

        // Self-backfill: if createdAt is missing, set it from Firebase Auth metadata
        if (user.createdAt == null) {
          final authCreationTime =
              FirebaseAuth.instance.currentUser?.metadata.creationTime;
          if (authCreationTime != null) {
            await _db
                .collection(FP.users(ids.estateId))
                .doc(ids.userId)
                .update({'created_at': authCreationTime});
            final backfilledUser = user.copyWith(createdAt: authCreationTime);
            state = UserState(AsyncData(backfilledUser), UserLoadingState.idle);
            watchEstateFeatures(backfilledUser.estateId);
            return;
          }
        }

        // Only emit if data actually changed to avoid unnecessary rebuilds
        // Or just emit it
        state = UserState(AsyncData(user), UserLoadingState.idle);

        // Start watching the estate's features for real-time updates
        watchEstateFeatures(user.estateId);
      }, onError: (e) {
        print(e);
        if (state.user is AsyncLoading) {
          state = UserState(
            AsyncError(e, StackTrace.current),
            UserLoadingState.idle,
          );
        }
      });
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

  /// Clears the current user data (used on logout).
  /// Sets the state back to loading without triggering a fetch.
  void clearUser() {
    _userSubscription?.cancel();
    _featureSubscription?.cancel();
    state = UserState(const AsyncLoading(), UserLoadingState.idle);
  }

  /// Watches the estate's features and updates the user's features in real-time
  /// Call this method after the user is loaded to start listening for feature changes
  void watchEstateFeatures(String estateId) {
    if (_featureSubscription != null) return;
    final featuresRepository = _ref.read(featuresRepositoryProvider);

    _featureSubscription = featuresRepository.watchEstateFeatures(estateId).listen((updatedFeatures) {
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
  
  @override
  void dispose() {
    _userSubscription?.cancel();
    _featureSubscription?.cancel();
    super.dispose();
  }

  Future<DateTime?> getPrincipalCreationTime() async {
    final user = state.user.value;
    final principalResidentId = user?.principalResidentId;
    if (principalResidentId != null) {
      final docList = await _db
          .collection(FP.usersGlobal)
          .where('user_type', isEqualTo: 'user')
          .where('uid', isEqualTo: principalResidentId)
          .limit(1)
          .get();

      if (docList.docs.isEmpty) {
        throw Exception('User not found');
      }

      final EstateUser user = EstateUser.fromMap(docList.docs.first.data());
      return user.createdAt;
    }
    return DateTime.now();
  }
}

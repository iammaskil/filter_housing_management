import 'package:filter_housing_management_app/src/modules/terms/repository/terms_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether [userId] has accepted the terms locally (cached on-device,
/// independent of whether the server has synced yet).
///
/// Pre-warmed by the splash screen on startup or post-login. Because
/// `FutureProvider.family` (no `.autoDispose`) caches by argument for the
/// lifetime of the app, whoever calls it first populates the cache; everyone
/// after gets `AsyncData` immediately.
final localTermsAcceptedProvider =
    FutureProvider.family<bool, String>((ref, userId) async {
  final termsRepo = ref.watch(termsRepositoryProvider);
  return await termsRepo.hasAcceptedLocally(userId);
});

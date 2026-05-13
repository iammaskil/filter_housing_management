import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/firestore_paths.dart';
import 'package:filter_housing_management_app/src/common/model/features.dart';
import 'package:filter_housing_management_app/src/common/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../utils/utils.dart' as reader;

final featuresRepositoryProvider =
    Provider<FeaturesRepository>((ref) => FeaturesRepository(ref.read));

class FeaturesRepository {
  FeaturesRepository(this._reader);

  final reader.Reader _reader;

  FirebaseFirestore get _db => _reader(Dependency.database);

  String get _eId => _reader(userProvider).user.value!.estateId;

  /// Stream to watch a specific estate's features in real-time
  /// Returns a stream of [Features] that updates whenever the estate's features change
  Stream<Features> watchEstateFeatures(String estateId) {
    return _db.collection(FP.estatesRoot).doc(estateId).snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) {
        return Features.basePlan();
      }

      final data = snapshot.data()!;
      if (data.containsKey('features') && data['features'] != null) {
        return Features.fromMap(data['features'] as Map<String, dynamic>);
      }

      return Features.basePlan();
    });
  }

  /// One-time fetch of estate features
  Future<Features> getEstateFeatures(String estateId) async {
    try {
      final snapshot = await _db.collection(FP.estatesRoot).doc(estateId).get();

      if (!snapshot.exists || snapshot.data() == null) {
        return Features.basePlan();
      }

      final data = snapshot.data()!;
      if (data.containsKey('features') && data['features'] != null) {
        return Features.fromMap(data['features'] as Map<String, dynamic>);
      }

      return Features.basePlan();
    } catch (e) {
      print('Error fetching features: $e');
      return Features.basePlan();
    }
  }
}

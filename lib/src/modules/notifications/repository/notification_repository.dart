import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:filter_housing_management_app/src/common/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../utils/utils.dart' as reader;

final notificationRepositoryProvider =
    Provider<NotificationRepository>((ref) => NotificationRepository(ref.read));

class NotificationRepository {
  NotificationRepository(this._reader);
  final reader.Reader _reader;

  FirebaseFirestore get db => _reader(Dependency.database);

  Stream<QuerySnapshot> getNotifications() {
    return db.collection('notifications').snapshots();
  }

  Future<void> addUserToViewedUsersList(String notificationId, String userId) async {
    try {
      final notificationReference = db.collection('notifications').doc(notificationId);

      final notificationSnapshot = await notificationReference.get();
      final data = notificationSnapshot.data() as Map<String, dynamic>;

      List<dynamic> usersViewedList = (data['users_viewed']);

      // Check if the user ID is not already in the "users_viewed" list
      if (!usersViewedList.contains(userId)) {
        // Add the user ID to the list
        usersViewedList.add(userId);

        // Update the document with the new "users_viewed" list
        await notificationReference.update({'users_viewed': usersViewedList});
      }
    } catch (e) {
      print('Error adding user to viewed users list: $e');
    }
  }
}

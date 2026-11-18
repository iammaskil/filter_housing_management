import 'package:flutter_test/flutter_test.dart';
import 'package:filter_housing_management_app/src/modules/complaints/repository/complaint_message_writer.dart';

void main() {
  group('ComplaintMessageWriter.decrementUnreadCounts', () {
    test('decrements only recipients who had not read the message', () {
      final result = ComplaintMessageWriter.decrementUnreadCounts(
        currentCounts: const {'resident': 3, 'manager': 2, 'technician': 1},
        recipients: const ['resident', 'manager', 'technician'],
        readBy: const ['resident', 'technician'],
      );

      expect(result, {'resident': 3, 'manager': 1, 'technician': 1});
    });

    test('does not make a participant unread count negative', () {
      final result = ComplaintMessageWriter.decrementUnreadCounts(
        currentCounts: const {'manager': 0},
        recipients: const ['manager'],
        readBy: const [],
      );

      expect(result, {'manager': 0});
    });
  });
}

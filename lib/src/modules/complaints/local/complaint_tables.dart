import 'package:drift/drift.dart';

@DataClassName('HousingLocalComplaintRecord')
class LocalComplaints extends Table {
  TextColumn get complaintId => text()();
  TextColumn get estateId => text()();
  TextColumn get userId => text()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get complaintJson => text()();

  @override
  Set<Column> get primaryKey => {estateId, complaintId};
}

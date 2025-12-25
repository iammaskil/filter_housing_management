import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';


abstract class Dependency {
  static Provider<FirebaseFirestore> get database => _databaseProvider;
  static Provider<FirebaseAuth> get auth => _authProvider;
  static Provider<FirebaseStorage> get storage => _storageProvider;
  static Provider<FirebaseMessaging> get message => _messageProvider;
}

final _databaseProvider =
    Provider<FirebaseFirestore>((ref) => FirebaseFirestore.instance);
final _authProvider = Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);
final _storageProvider =
    Provider<FirebaseStorage>((ref) => FirebaseStorage.instance);
final _messageProvider =
    Provider<FirebaseMessaging>((ref) => FirebaseMessaging.instance);

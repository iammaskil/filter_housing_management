import 'dart:io';

import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ComplaintLoadingState { idle, loading, uploadingMedia, creating, success }

class ComplaintState {
  final AsyncValue<Complaint> complaint;
  final File? file;
  final ComplaintLoadingState loadingState;
  final String loadingMessage;
  ComplaintState({
    required this.complaint,
    this.file,
    required this.loadingState,
    this.loadingMessage = 'Creating complaint...',
  });

  ComplaintState copyWith({
    AsyncValue<Complaint>? complaint,
    File? file,
    ComplaintLoadingState? loadingState,
    String? loadingMessage,
  }) {
    return ComplaintState(
      complaint: complaint ?? this.complaint,
      file: file ?? this.file,
      loadingState: loadingState ?? this.loadingState,
      loadingMessage: loadingMessage ?? this.loadingMessage,
    );
  }
}

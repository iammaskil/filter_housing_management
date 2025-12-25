import 'dart:io';

import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ComplaintLoadingState { idle, loading }

class ComplaintState {
  final AsyncValue<Complaint> complaint;
  final File? file;
  final ComplaintLoadingState loadingState;
  ComplaintState({
    required this.complaint,
    this.file,
    required this.loadingState,
  });

  ComplaintState copyWith({
    AsyncValue<Complaint>? complaint,
    File? file,
    ComplaintLoadingState? loadingState,
  }) {
    return ComplaintState(
      complaint: complaint ?? this.complaint,
      file: file ?? this.file,
      loadingState: loadingState ?? this.loadingState,
    );
  }
}

import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oktoast/oktoast.dart';

typedef Reader = T Function<T>(ProviderBase<T> provider);
void closeKeyboard(context) => FocusScope.of(context).unfocus();

String timeConvert(String timeStr) {
  // Check if the time string ends with "M" or "HR"
  if (timeStr.endsWith('M')) {
    // If it ends with "M", convert the string to minutes and return the string with " minutes"
    int minutes = int.parse(timeStr.substring(0, timeStr.length - 1));
    if (minutes >= 60) {
      int hours = minutes ~/ 60;
      minutes = minutes % 60;
      return '$hours hour and $minutes minutes';
    } else {
      return '${timeStr.substring(0, timeStr.length - 1)} minutes';
    }
  } else if (timeStr.endsWith('HR')) {
    // If it ends with "HR", return the string with " hours"
    if (timeStr == '1HR') {
      return '1 hour';
    } else {
      return '${timeStr.substring(0, timeStr.length - 2)} hours';
    }
  } else {
    // If it doesn't end with "M" or "HR", raise an error
    throw ArgumentError('Invalid time string: $timeStr');
  }
}

void showToastMessage(String message, bool isError, {int? duration}) {
  showToast(
    " $message ",
    duration: Duration(seconds: duration ?? 2),
    position: ToastPosition.top,
    backgroundColor: isError ? AppColors.error : AppColors.primary,
    radius: 8,
    textStyle: AppTextStyles.cardTitle.copyWith(color: Colors.white),
  );
}

void showFeatureNotAvailable(BuildContext context, String featureName) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('$featureName is not available for your estate'),
      backgroundColor: Colors.red.shade600,
      duration: const Duration(seconds: 2),
    ),
  );
}

const String oneSignalApiKey =
    "MzE3ODFiYjEtMDMwMC00ZmQ4LThkOTMtN2MyYmMwYjEwMDhm";
const String oneSignalAppId = "4b4528f3-4738-4dc5-ba04-d2804944fb15";

final Map<String, String> headers = {
  "Content-Type": "application/json",
  "Authorization": "Basic $oneSignalApiKey",
};

final Uri oneSignalUri =
    Uri.parse("https://onesignal.com/api/v1/notifications");


import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/model/meeting_model.dart';
import 'package:filter_housing_management_app/src/common/model/notifications_model.dart';
import 'package:filter_housing_management_app/src/common/model/polls.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sizer/sizer.dart';

extension SizedBoxSpacing on num {
  Widget sW() => SizedBox(width: w);
  Widget sH() => SizedBox(height: h);
}

extension FormatDateTime on DateTime {
  String onlyMonthAndDay() {
    String suffix = '';
    switch (day % 10) {
      case 1:
        suffix = 'st';
        break;
      case 2:
        suffix = 'nd';
        break;
      case 3:
        suffix = 'rd';
        break;
      default:
        suffix = 'th';
        break;
    }

    return '$day$suffix ${DateFormat('MMM').format(this)}';
  }

  String formatDateMMMDYYY() {
    String formattedDate = DateFormat("MMMM d, yyyy").format(this);
    return formattedDate;
  }

  String getTimeInAmAndPm() {
    final formatter = DateFormat('hh:mm a');

    final formattedTime = formatter.format(this);

    return formattedTime;
  }
}

extension FormatDateProp on String {
  String timeConvert() {
    String timeStr = this;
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

  String getTimeInAmAndPm() {
    // Create a formatter for the time in AM and PM format.
    final formatter = DateFormat('hh:mm a');

    // Format the time.
    final formattedTime = formatter.format(DateTime.parse(this));

    return formattedTime;
  }

  String formatDateExt() {
    String formattedDate =
        DateFormat("MMMM d, yyyy").format(DateTime.parse(this));
    return formattedDate;
  }

  String onlyMonthAndDay() {
    // Get the day of the month
    final date = DateTime.parse(this);
    int day = date.day;

    // Determine the ordinal suffix
    String suffix = '';
    switch (day % 10) {
      case 1:
        suffix = 'st';
        break;
      case 2:
        suffix = 'nd';
        break;
      case 3:
        suffix = 'rd';
        break;
      default:
        suffix = 'th';
        break;
    }

    // Format the date with the ordinal suffix
    return '${date.day}$suffix ${DateFormat('MMM').format(date)}';
  }

  // Format the DateTime into the desired format
}

extension InvitationGroupList on List<Invite> {
  List<Map<String, List<Invite>>> sortList() {
    final invites = this;
    invites.sort((a, b) {
      final createdAtA = a.createdAt;
      final createdAtB = b.createdAt;
      return createdAtB.compareTo(createdAtA);
    });
    Map<String, List<Invite>> groupedMap = {};
    for (var item in invites) {
      final createdAt = item.createdAt.formatDateMMMDYYY();
      if (!groupedMap.containsKey(createdAt)) {
        groupedMap[createdAt] = [];
      }
      groupedMap[createdAt]!.add(item);
    }
    groupedMap.forEach((key, value) {
      value.sort((a, b) {
        final createdAtA = b.createdAt;
        final createdAtB = a.createdAt;
        return createdAtA.compareTo(createdAtB);
      });
    });
    List<Map<String, List<Invite>>> result = [];
    groupedMap.forEach((key, value) {
      final mapEntry = {key: value};
      result.add(mapEntry);
    });
    return result;
  }
}

extension DateTimeExtension on TimeOfDay {
  DateTime applied() {
    DateTime now = DateTime.now();
    return DateTime(now.year, now.month, now.day, hour, minute);
  }
}

extension NotificationGroupList on List<NotificationModel> {
  List<Map<String, List<NotificationModel>>> sortList() {
    final notifications = this;
    notifications.sort((a, b) {
      final createdAtA = a.createdDate;
      final createdAtB = b.createdDate;
      return createdAtB.compareTo(createdAtA);
    });
    Map<String, List<NotificationModel>> groupedMap = {};
    for (var item in notifications) {
      final createdAt = item.createdDate.formatDateMMMDYYY();
      if (!groupedMap.containsKey(createdAt)) {
        groupedMap[createdAt] = [];
      }
      groupedMap[createdAt]!.add(item);
    }
    // Sort the sub-invite lists by start time
    groupedMap.forEach((key, value) {
      value.sort((a, b) {
        final createdAtA = b.createdDate;
        final createdAtB = a.createdDate;
        return createdAtA.compareTo(createdAtB);
      });
    });
    List<Map<String, List<NotificationModel>>> result = [];
    groupedMap.forEach((key, value) {
      final mapEntry = {key: value};
      result.add(mapEntry);
    });
    return result;
  }
}

extension ComplaintListGroupList on List<Complaint> {
  List<Map<String, List<Complaint>>> sortList() {
    final complaints = this;
    complaints.sort((a, b) {
      final createdAtA = a.createdAt;
      final createdAtB = b.createdAt;
      return createdAtB.compareTo(createdAtA);
    });
    Map<String, List<Complaint>> groupedMap = {};
    for (var item in complaints) {
      final createdAt = DateFormat("MMMM d, yyyy").format(item.createdAt);
      if (!groupedMap.containsKey(createdAt)) {
        groupedMap[createdAt] = [];
      }
      groupedMap[createdAt]!.add(item);
    }
    groupedMap.forEach((key, value) {
      value.sort((a, b) {
        final createdAtA = b.createdAt;
        final createdAtB = a.createdAt;
        return createdAtA.compareTo(createdAtB);
      });
    });
    // Sort the sub-invite lists by start time
    List<Map<String, List<Complaint>>> result = [];
    groupedMap.forEach((key, value) {
      final mapEntry = {key: value};
      result.add(mapEntry);
    });
    return result;
  }
}

extension PollListGroupList on List<Poll> {
  List<Map<String, List<Poll>>> sortList() {
    final polls = this;
    polls.sort((a, b) {
      final createdAtA = a.createdAt;
      final createdAtB = b.createdAt;
      return createdAtB.compareTo(createdAtA);
    });

    Map<String, List<Poll>> groupedMap = {};
    for (var item in polls) {
      final createdAt = item.createdAt.formatDateExt();
      if (!groupedMap.containsKey(createdAt)) {
        groupedMap[createdAt] = [];
      }
      groupedMap[createdAt]!.add(item);
    }

    groupedMap.forEach((key, value) {
      value.sort((a, b) {
        final createdAtA = b.createdAt;
        final createdAtB = a.createdAt;
        return createdAtA.compareTo(createdAtB);
      });
    });

    // Sort the sub-invite lists by start time
    List<Map<String, List<Poll>>> result = [];
    groupedMap.forEach((key, value) {
      final mapEntry = {key: value};
      result.add(mapEntry);
    });
    return result;
  }
}

extension MeetingListGroupList on List<Meeting> {
  List<Map<String, List<Meeting>>> sortList() {
    final meetings = this;
    meetings.sort((a, b) {
      final createdAtA = a.createdAt;
      final createdAtB = b.createdAt;
      return createdAtB.compareTo(createdAtA);
    });

    Map<String, List<Meeting>> groupedMap = {};
    for (var item in meetings) {
      final createdAt = item.createdAt.formatDateExt();
      if (!groupedMap.containsKey(createdAt)) {
        groupedMap[createdAt] = [];
      }
      groupedMap[createdAt]!.add(item);
    }
    groupedMap.forEach((key, value) {
      value.sort((a, b) {
        final createdAtA = b.createdAt;
        final createdAtB = a.createdAt;
        return createdAtA.compareTo(createdAtB);
      });
    });
    // Sort the sub-invite lists by start time
    List<Map<String, List<Meeting>>> result = [];
    groupedMap.forEach((key, value) {
      final mapEntry = {key: value};
      result.add(mapEntry);
    });
    return result;
  }
}

DateTime parseStartTime(String? startTime) {
  if (startTime == null || startTime.isEmpty) {
    return DateTime(0);
  }

  final timeParts = startTime.toLowerCase().split(' ');
  final time = timeParts[0];
  final amOrPm = timeParts[1];

  final timeDigits = time.split(':');
  int hour = int.parse(timeDigits[0]);
  final minute = int.parse(timeDigits[1].replaceAll(RegExp('[a-z]'), ''));

  if (amOrPm == 'pm' && hour != 12) {
    hour += 12;
  }

  return DateTime(0, 1, 1, hour, minute);
}

DateTime combineDateAndTimeExt(String date, String time) {
  // Parse the date in the format "YYYY-MM-DD"
  final dateParts = date.split('-');
  final year = int.parse(dateParts[0]);
  final month = int.parse(dateParts[1]);
  final day = int.parse(dateParts[2]);

  // Parse the time using the modified parseStartTime function
  final timeDateTime = parseStartTime(time);

  // Create a new DateTime object with both date and time components
  final combinedDateTime =
      DateTime(year, month, day, timeDateTime.hour, timeDateTime.minute);

  return combinedDateTime;
}

DateTime parseStartTimeExt(String time) {
  final timeDigits = time.split(':');
  int hour = int.parse(timeDigits[0]);
  final minute = int.parse(timeDigits[1].replaceAll(RegExp('[a-z]'), ''));

  if (hour == 12) {
    // Noon or midnight, so keep it as is
    return DateTime(0, 1, 1, hour, minute);
  } else {
    // Check if the time is in the afternoon (pm)
    if (time.toLowerCase().contains('pm')) {
      hour += 12;
    }

    return DateTime(0, 1, 1, hour, minute);
  }
}

DateTime addTimeToCurrent(String timeValue) {
  // Regular expressions to extract hours and minutes
  final hourRegExp = RegExp(r'(\d+)HR', caseSensitive: false);
  final minuteRegExp = RegExp(r'(\d+)M', caseSensitive: false);

  int hours = 0;
  int minutes = 0;

  // Extract hours
  final hourMatch = hourRegExp.firstMatch(timeValue);
  if (hourMatch != null) {
    hours = int.parse(hourMatch.group(1)!);
  }

  // Extract minutes
  final minuteMatch = minuteRegExp.firstMatch(timeValue);
  if (minuteMatch != null) {
    minutes = int.parse(minuteMatch.group(1)!);
  }

  // Calculate the duration to add
  final duration = Duration(hours: hours, minutes: minutes);

  // Add the duration to the current time
  return DateTime.now().add(duration);
}

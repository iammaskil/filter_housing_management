import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/complaint.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:flutter/material.dart';

Widget buildStatusWidget(String status) {
  Color color;
  String text;

  switch (status) {
    case StatusType.completed:
      text = 'Completed';
      color = AppColors.teal;
      break;
    case StatusType.inProgress:
      text = 'In Progress';
      color = Colors.orange.shade700;
      break;
    case StatusType.assigned:
      text = 'Assigned';
      color = Colors.blue.shade700;
      break;
    case StatusType.assessment:
      text = 'Assessment';
      color = Colors.purple.shade600;
      break;
    case StatusType.pendingApproval:
      text = 'Pending Approval';
      color = Colors.amber.shade800;
      break;
    case StatusType.approved:
      text = 'Approved';
      color = AppColors.teal;
      break;
    case StatusType.pendingSignoff:
      text = 'Pending Sign-off';
      color = Colors.cyan.shade700;
      break;
    case StatusType.pending:
      text = 'Pending';
      color = Colors.yellow.shade800;
      break;
    case StatusType.cancelled:
      text = 'Cancelled';
      color = AppColors.greyText;
      break;
    case StatusType.close:
    case 'Closed':
      text = 'Closed';
      color = AppColors.error;
      break;
    case StatusType.unread:
      text = 'Unread';
      color = AppColors.greyText;
      break;
    case StatusType.acknowledged:
      text = 'Acknowledged';
      color = Colors.blue.shade600;
      break;
    case StatusType.open:
    default:
      text = 'Open';
      color = AppColors.primary;
      break;
  }

  return Text(
    text,
    style: AppTextStyles.estateInfoCardText.copyWith(
      fontSize: 11.rf,
      fontWeight: FontWeight.w800,
      color: color,
    ),
  );
}

import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/access_card_request.dart';
import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/state/access_cards_state.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/feature_access_guard.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';
import 'package:go_router/go_router.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';

class AccessCardsMemberScreen extends ConsumerWidget {
  const AccessCardsMemberScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(myCardRequestStatusProvider);
    final user = ref.watch(userProvider).user.value;
    final isMember = ref.read(isMemberProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        title: Text('My Access Cards',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.rf)),
        centerTitle: true,
        backgroundColor: Colors.transparent,

        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: statusAsync.when(
          data: (requests) {
            return FeatureAccessGuard(
              feature: FeatureName.accessCards,
              isMember: isMember,
              child: Stack(
                children: [
                  if (requests.isEmpty)
                    _buildEmptyState(context, user)
                  else
                    ListView.separated(
                      padding: EdgeInsets.fromLTRB(5.w, 2.h, 5.w, 10.h),
                      itemCount: requests.length,
                      separatorBuilder: (_, __) => SizedBox(height: 1.5.h),
                      itemBuilder: (context, index) {
                        final req = requests[index];
                        return _MemberCardTile(
                            request: req,
                            userName: user?.name,
                            userImage: user?.imageUrl);
                      },
                    ),
              
                  // Floating "Request New Card" button
                  if (user != null)
                    Positioned(
                      bottom: 3.h,
                      left: 5.w,
                      right: 5.w,
                      child: _buildRequestCardButton(
                        context,
                        user,
                        requests,
                      ),
                    ),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('Error: $err')),
        ),
      ),
    );
  }

  Widget _buildRequestCardButton(
    BuildContext context,
    user,
    List<AccessCardRequest> requests,
  ) {
    // Check if member has an active, non-blacklisted card
    final hasActiveCard = requests.any((req) =>
        req.status == CardRequestStatus.issued &&
        req.isActive &&
        !req.isBlacklisted);

    const enabledButtonTooltip = 'Request a new access card';
    const disabledButtonTooltip =
        'You already have an active card. Only request a new card if your current one is blacklisted.';

    return Tooltip(
      message: hasActiveCard ? disabledButtonTooltip : enabledButtonTooltip,
      child: ElevatedButton.icon(
        onPressed: hasActiveCard
            ? null
            : () {
                context.push(
                  '/card-detail',
                  extra: {
                    'targetId': user.uid,
                    'targetName': user.name,
                    'targetType': 'member',
                    'imageUrl': user.imageUrl,
                    'requestId': null,
                    'isNewRequest': true,
                  },
                );
              },
        icon: const Icon(Icons.add_card_rounded),
        label: Padding(
          padding: EdgeInsets.symmetric(vertical: 1.5.h),
          child: Text(
            'Request New Card',
            style: TextStyle(fontSize: 12.5.rf, fontWeight: FontWeight.w700),
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: hasActiveCard ? Colors.grey.shade400 : AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: hasActiveCard ? 0 : 4,

        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, user) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(8.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(5.w),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,

              ),
              child: Icon(Icons.credit_card_off_rounded,
                  size: 10.h, color: Colors.grey.shade300),
            ),
            SizedBox(height: 4.h),
            Text(
              'No Access Cards',
              style: TextStyle(
                  fontSize: 16.rf,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1E293B)),
            ),
            SizedBox(height: 1.5.h),
            Text(
              'You have not requested any access cards yet. Tap the button below to request one from your principal.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 12.rf, color: Colors.grey.shade500, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberCardTile extends StatelessWidget {
  final AccessCardRequest request;
  final String? userName;
  final String? userImage;

  const _MemberCardTile({
    required this.request,
    this.userName,
    this.userImage,
  });

  @override
  Widget build(BuildContext context) {
    final isBlacklisted = request.isBlacklisted;
    final isBlocked = request.isBlocked ||
        (request.status == CardRequestStatus.issued && !request.isActive);
    final color = _getStatusColor(request.status, isBlocked, isBlacklisted);
    final statusText = _getStatusText(request.status, isBlocked, isBlacklisted, request);
    final icon = _getStatusIcon(request.status, isBlocked, isBlacklisted);

    return GestureDetector(
      onTap: () {
        context.push(
          '/card-detail',
          extra: {
            'targetId': request.targetId,
            'targetName': userName ?? 'Member',
            'targetType': 'member',
            'imageUrl': userImage,
            'requestId': request.id,
          },
        );
      },
      child: Container(
        padding: EdgeInsets.all(4.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.3), width: 1.5),

        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(3.w),
              decoration: BoxDecoration(
                  color: color.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 4.h),
            ),
            SizedBox(width: 4.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Access Card',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.rf,
                        color: const Color(0xFF1E293B)),
                  ),
                  SizedBox(height: 0.5.h),
                  Row(
                    children: [
                      Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle, color: color)),
                      SizedBox(width: 1.5.w),
                      Text(statusText,
                          style: TextStyle(
                              color: color,
                              fontSize: 11.rf,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Color(0xFFCBD5E1)),
          ],
        ),
      ),
    );
  }

  String _getStatusText(String? status, bool isBlocked, bool isBlacklisted, AccessCardRequest request) {
    if (isBlacklisted) return 'Blacklisted';
    if (isBlocked) {
      // Show the highest priority block reason
      if (request.primaryBlockReasonDisplay != null) {
        return request.primaryBlockReasonDisplay!;
      }
      return 'Deactivated';
    }
    switch (status) {
      case CardRequestStatus.pendingApproval:
        return 'Pending Approval';
      case CardRequestStatus.pendingPayment:
        return 'Awaiting Payment';
      case CardRequestStatus.paid:
        return 'Processing';
      case CardRequestStatus.issued:
        return 'Active';
      case CardRequestStatus.rejected:
        return 'Rejected';
      default:
        return 'Unknown';
    }
  }

  Color _getStatusColor(String? status, bool isBlocked, bool isBlacklisted) {
    if (isBlacklisted) return Colors.grey.shade800;
    if (isBlocked) return const Color(0xFFEF4444);
    switch (status) {
      case CardRequestStatus.pendingApproval:
        return const Color(0xFFF59E0B);
      case CardRequestStatus.pendingPayment:
        return const Color(0xFFF59E0B);
      case CardRequestStatus.paid:
        return const Color(0xFF3B82F6);
      case CardRequestStatus.issued:
        return const Color(0xFF10B981);
      case CardRequestStatus.rejected:
        return const Color(0xFFEF4444);
      default:
        return Colors.grey.shade400;
    }
  }

  IconData _getStatusIcon(String? status, bool isBlocked, bool isBlacklisted) {
    if (isBlacklisted) return Icons.block;
    if (isBlocked) return Icons.block_flipped;
    switch (status) {
      case CardRequestStatus.pendingApproval:
        return Icons.hourglass_empty_rounded;
      case CardRequestStatus.pendingPayment:
        return Icons.account_balance_wallet_outlined;
      case CardRequestStatus.paid:
        return Icons.settings_suggest_rounded;
      case CardRequestStatus.issued:
        return Icons.nfc_rounded;
      case CardRequestStatus.rejected:
        return Icons.cancel_outlined;
      default:
        return Icons.help_outline;
    }
  }
}

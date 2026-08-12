import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/payment_access_control.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/view/widget/card_detail_view.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/payments/widgets/feature_access_guard.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AccessCardsMemberScreen extends ConsumerWidget {
  const AccessCardsMemberScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userProvider).user.value;
    final isMember = ref.read(isMemberProvider);

    if (user == null) {
      return Scaffold(
        backgroundColor: AppColors.bgBase,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return FeatureAccessGuard(
      feature: FeatureName.accessCards,
      isMember: isMember,
      child: CardDetailScreen(
        targetId: user.uid,
        targetName: user.name,
        targetType: 'member',
        imageUrl: user.imageUrl,
      ),
    );
  }
}

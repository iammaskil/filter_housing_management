import 'package:filter_housing_management_app/src/modules/access_cards/view/widget/access_cards_screen_member.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/view/widget/access_cards_screen_principal.dart';
import 'package:filter_housing_management_app/src/modules/estate/provider/user_provider.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:filter_housing_management_app/src/common/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:filter_housing_management_app/src/utils/estate_provider.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';

class AccessCardsMain extends ConsumerWidget {
  const AccessCardsMain({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userState = ref.watch(userProvider);
    final estateState = ref.watch(estateProvider);
    final estateFeatures = estateState.estate.valueOrNull?.features;
    final accessCardsEnabled = estateFeatures?.accessCards ?? true;

    if (!accessCardsEnabled) {
      return Scaffold(
        appBar: const CustomAppBar(
          title: 'ACCESS CARDS',
          subtitle: 'Management',
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_clock_outlined,
                    size: 64, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                Text(
                  'Feature Not Available',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade700,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Access Cards are currently disabled for your estate by the management.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.subtitleRegular.copyWith(color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final isMemberType = ref.watch(isMemberTypeProvider);
    return isMemberType
        ? const AccessCardsMemberScreen()
        : const AccessCardsScreen();
  }
}

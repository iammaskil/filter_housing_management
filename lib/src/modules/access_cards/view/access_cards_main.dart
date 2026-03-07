import 'package:filter_housing_management_app/src/modules/access_cards/view/widget/access_cards_screen_member.dart';
import 'package:filter_housing_management_app/src/modules/access_cards/view/widget/access_cards_screen_principal.dart';
import 'package:filter_housing_management_app/src/modules/unit/state/unit_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AccessCardsMain extends ConsumerWidget {
  const AccessCardsMain({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMemberType = ref.watch(isMemberTypeProvider);
    return isMemberType
        ? const AccessCardsMemberScreen()
        : const AccessCardsScreen();
  }
}

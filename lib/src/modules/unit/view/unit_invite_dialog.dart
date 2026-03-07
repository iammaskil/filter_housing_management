// // ══════════════════════════════════════════════════════════════════════════════
// // MY UNIT FEATURE — COMMENTED OUT
// // To re-enable, uncomment everything below this banner.
// // ══════════════════════════════════════════════════════════════════════════════

// import 'package:filter_housing_management_app/src/common/colors.dart';
// import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
// import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
// import 'package:filter_housing_management_app/src/modules/unit/controller/unit_controller.dart';
// import 'package:filter_housing_management_app/src/modules/unit/repository/unit_repository.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:sizer/sizer.dart';

// /// Bottom sheet dialog for searching and inviting residents to a unit.
// ///
// /// Shows same-address suggestions first, then allows free text search.
// class UnitInviteDialog extends ConsumerStatefulWidget {
//   const UnitInviteDialog({super.key});

//   @override
//   ConsumerState<UnitInviteDialog> createState() => _UnitInviteDialogState();
// }

// class _UnitInviteDialogState extends ConsumerState<UnitInviteDialog> {
//   final _searchController = TextEditingController();
//   List<EstateUser> _suggestions = [];
//   List<EstateUser> _searchResults = [];
//   bool _isLoading = false;
//   bool _isSearching = false;

//   @override
//   void initState() {
//     super.initState();
//     _loadSuggestions();
//   }

//   @override
//   void dispose() {
//     _searchController.dispose();
//     super.dispose();
//   }

//   Future<void> _loadSuggestions() async {
//     setState(() => _isLoading = true);
//     try {
//       final repo = ref.read(unitRepositoryProvider);
//       final results = await repo.searchResidents(sameAddressOnly: true);
//       if (mounted) {
//         setState(() {
//           _suggestions = results;
//           _isLoading = false;
//         });
//       }
//     } catch (e) {
//       if (mounted) setState(() => _isLoading = false);
//     }
//   }

//   Future<void> _search(String query) async {
//     if (query.trim().isEmpty) {
//       setState(() {
//         _searchResults = [];
//         _isSearching = false;
//       });
//       return;
//     }

//     setState(() => _isSearching = true);
//     try {
//       final repo = ref.read(unitRepositoryProvider);
//       final results = await repo.searchResidents(query: query);
//       if (mounted) {
//         setState(() {
//           _searchResults = results;
//           _isSearching = false;
//         });
//       }
//     } catch (e) {
//       if (mounted) setState(() => _isSearching = false);
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       height: 75.h,
//       decoration: const BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//       ),
//       child: Column(
//         children: [
//           // Handle bar
//           Container(
//             margin: const EdgeInsets.only(top: 12),
//             width: 40,
//             height: 4,
//             decoration: BoxDecoration(
//               color: Colors.grey.shade300,
//               borderRadius: BorderRadius.circular(2),
//             ),
//           ),
//           Padding(
//             padding: const EdgeInsets.all(16),
//             child: Text('Invite Resident', style: AppTextStyles.appBarTitle),
//           ),

//           // Search field
//           Padding(
//             padding: EdgeInsets.symmetric(horizontal: 5.w),
//             child: TextField(
//               controller: _searchController,
//               onChanged: _search,
//               decoration: InputDecoration(
//                 hintText: 'Search by name or phone number',
//                 hintStyle: AppTextStyles.hintText,
//                 prefixIcon: Icon(Icons.search, color: Colors.grey.shade500),
//                 border: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(12),
//                   borderSide: BorderSide(color: Colors.grey.shade300),
//                 ),
//                 enabledBorder: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(12),
//                   borderSide: BorderSide(color: Colors.grey.shade300),
//                 ),
//                 focusedBorder: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(12),
//                   borderSide: BorderSide(color: AppColors.primary),
//                 ),
//                 contentPadding:
//                     const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
//               ),
//             ),
//           ),

//           const SizedBox(height: 12),

//           // Results
//           Expanded(
//             child: _isLoading
//                 ? const Center(child: CircularProgressIndicator())
//                 : _buildResultsList(),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildResultsList() {
//     final displayList =
//         _searchController.text.isNotEmpty ? _searchResults : _suggestions;

//     if (_isSearching) {
//       return const Center(child: CircularProgressIndicator());
//     }

//     if (displayList.isEmpty) {
//       final message = _searchController.text.isNotEmpty
//           ? 'No residents found matching your search'
//           : 'No residents at your address available to invite';

//       return Center(
//         child: Padding(
//           padding: const EdgeInsets.all(24),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               Icon(Icons.person_search, color: Colors.grey.shade400, size: 48),
//               const SizedBox(height: 12),
//               Text(
//                 message,
//                 style: AppTextStyles.caption,
//                 textAlign: TextAlign.center,
//               ),
//               if (_searchController.text.isEmpty) ...[
//                 const SizedBox(height: 8),
//                 Text(
//                   'Try searching by name or phone number',
//                   style: AppTextStyles.smallLabel,
//                   textAlign: TextAlign.center,
//                 ),
//               ],
//             ],
//           ),
//         ),
//       );
//     }

//     return ListView.builder(
//       padding: EdgeInsets.symmetric(horizontal: 5.w),
//       itemCount: displayList.length +
//           (_searchController.text.isEmpty && _suggestions.isNotEmpty ? 1 : 0),
//       itemBuilder: (context, index) {
//         // Section header for suggestions
//         if (index == 0 &&
//             _searchController.text.isEmpty &&
//             _suggestions.isNotEmpty) {
//           return Padding(
//             padding: const EdgeInsets.only(bottom: 8, top: 4),
//             child: Text(
//               'Same Address Suggestions',
//               style: AppTextStyles.smallLabel
//                   .copyWith(fontWeight: FontWeight.w600),
//             ),
//           );
//         }

//         final adjustedIndex =
//             _searchController.text.isEmpty && _suggestions.isNotEmpty
//                 ? index - 1
//                 : index;

//         if (adjustedIndex < 0 || adjustedIndex >= displayList.length) {
//           return const SizedBox.shrink();
//         }

//         final resident = displayList[adjustedIndex];
//         return _buildResidentTile(resident);
//       },
//     );
//   }

//   Widget _buildResidentTile(EstateUser resident) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 8),
//       child: ListTile(
//         contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
//         shape: RoundedRectangleBorder(
//           borderRadius: BorderRadius.circular(12),
//           side: BorderSide(color: Colors.grey.shade200),
//         ),
//         leading: CircleAvatar(
//           backgroundColor: AppColors.primaryLight,
//           child: Text(
//             resident.name.isNotEmpty ? resident.name[0].toUpperCase() : '?',
//             style: AppTextStyles.cardTitle.copyWith(color: AppColors.primary),
//           ),
//         ),
//         title: Text(resident.name, style: AppTextStyles.body),
//         subtitle: Text(resident.address, style: AppTextStyles.caption),
//         trailing: ElevatedButton(
//           onPressed: () async {
//             final success = await ref
//                 .read(unitControllerProvider)
//                 .acceptAssignedMember(resident.uid);
//             if (success && mounted) {
//               Navigator.pop(context);
//             }
//           },
//           style: ElevatedButton.styleFrom(
//             backgroundColor: AppColors.primary,
//             foregroundColor: Colors.white,
//             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//             shape: RoundedRectangleBorder(
//               borderRadius: BorderRadius.circular(8),
//             ),
//             textStyle: AppTextStyles.smallLabel
//                 .copyWith(color: Colors.white, fontWeight: FontWeight.w600),
//           ),
//           child: const Text('Accept'),
//         ),
//       ),
//     );
//   }
// }

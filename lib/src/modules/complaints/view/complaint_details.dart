
// class ComplaintDetails extends ConsumerWidget {
//   final ComplaintChat complaintChat;

//   const ComplaintDetails({
//     super.key,
//     required this.complaintChat,
//   });

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final userNotfier = ref.read(userProvider.notifier);
//     final complaintNotifier = ref.read(complainrControllerProvider.notifier);
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Compliants'),
//       ),
//       body: StreamBuilder(
//         stream: complaintNotifier.getComplaints,
//         builder: (context, complaintSnapshot) {
//           if (complaintSnapshot.hasData) {
//             List<Complaint> compalints = [];

//             for (var data in complaintSnapshot.data!.docs) {
//               data.data();

//               compalints
//                   .add(Complaint.fromMap(data.data() as Map<String, dynamic>));
//             }
//             //encode complaint data

//             final complaint = compalints.firstWhere(
//               (complaint) =>
//                   complaintChat.complaint.complaintId == complaint.complaintId,
//             );

//             return StreamBuilder(
//               stream: userNotfier.usersStream,
//               builder: (context, userSnapshot) {
//                 if (userSnapshot.hasData) {
//                   //encode userData
//                   List<EstateUser> users = [];

//                   for (var data in userSnapshot.data!.docs) {
//                     data.data();

//                     users.add(
//                       EstateUser.fromMap(data.data() as Map<String, dynamic>),
//                     );
//                   }

//                   final user = users.firstWhere(
//                       (user) => user.uid == complaintChat.complaint.userId);

//                   return StreamBuilder(
//                     stream: userNotfier.estateStream,
//                     builder: (context, estateSnapshot) {
//                       // encode estate  Data
//                       if (estateSnapshot.hasData) {
//                         List<Estate> estates = [];

//                         for (var data in estateSnapshot.data!.docs) {
//                           data.data();

//                           estates.add(
//                             Estate.fromMap(data.data() as Map<String, dynamic>),
//                           );
//                         }

//                         final estate = estates.firstWhere((estate) =>
//                             estate.estateId ==
//                             complaintChat.complaint.estateid);

//                         return ComplaintChatScreen(
//                           complaintChat: ComplaintChat(
//                             complaint: complaint,
//                             userName: user.name,
//                             userImageUrl: user.imageUrl,
//                             estateName: estate.name,
//                             estateImageUrl: estate.imageUrl,
//                           ),
//                         );
//                       } else {
//                         return ComplaintChatScreen(
//                             complaintChat: complaintChat);
//                       }
//                     },
//                   );
//                 } else {
//                   return ComplaintChatScreen(complaintChat: complaintChat);
//                 }
//               },
//             );
//           } else {
//             return ComplaintChatScreen(complaintChat: complaintChat);
//           }
//         },
//       ),
//     );
//   }
// }

// class ComplaintChatScreen extends StatelessWidget {
//   const ComplaintChatScreen({
//     super.key,
//     required this.complaintChat,
//   });

//   final ComplaintChat complaintChat;

//   @override
//   Widget build(BuildContext context) {
//     return SingleChildScrollView(
//       child: Padding(
//         padding: const EdgeInsets.symmetric(horizontal: 20),
//         child: Column(
//           children: [
//           ManagerBubble(complaintChat: complaintChat),
//             UserBubble(complaintChat: complaintChat)
//           ],
//         ),
//       ),
//     );
//   }
// }

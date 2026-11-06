// import 'package:filter_housing_management_app/src/common/colors.dart';
// import 'package:flutter/material.dart';

// /// Animated "..." typing indicator bubble shown when the other party is typing.
// class TypingBubble extends StatefulWidget {
//   final bool isManager; // true = show on left (manager typing), false = right
//   const TypingBubble({super.key, this.isManager = true});

//   @override
//   State<TypingBubble> createState() => _TypingBubbleState();
// }

// class _TypingBubbleState extends State<TypingBubble>
//     with TickerProviderStateMixin {
//   final List<AnimationController> _controllers = [];
//   final List<Animation<double>> _animations = [];

//   @override
//   void initState() {
//     super.initState();
//     for (int i = 0; i < 3; i++) {
//       final controller = AnimationController(
//         vsync: this,
//         duration: const Duration(milliseconds: 600),
//       )..repeat(reverse: true);

//       final animation = Tween<double>(begin: 0.3, end: 1.0).animate(
//         CurvedAnimation(
//           parent: controller,
//           curve: Interval(i * 0.2, 1.0, curve: Curves.easeInOut),
//         ),
//       );

//       _controllers.add(controller);
//       _animations.add(animation);

//       // Stagger start
//       Future.delayed(Duration(milliseconds: i * 160), () {
//         if (mounted) controller.repeat(reverse: true);
//       });
//     }
//   }

//   @override
//   void dispose() {
//     for (final c in _controllers) {
//       c.dispose();
//     }
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Align(
//       alignment:
//           widget.isManager ? Alignment.centerLeft : Alignment.centerRight,
//       child: Container(
//         margin: const EdgeInsets.only(bottom: 6, left: 12, right: 12),
//         padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
//         decoration: BoxDecoration(
//           color: widget.isManager ? Colors.grey.shade100 : AppColors.primary,
//           borderRadius: BorderRadius.only(
//             topLeft: const Radius.circular(18),
//             topRight: const Radius.circular(18),
//             bottomLeft: widget.isManager
//                 ? const Radius.circular(4)
//                 : const Radius.circular(18),
//             bottomRight: widget.isManager
//                 ? const Radius.circular(18)
//                 : const Radius.circular(4),
//           ),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withValues(alpha: 0.06),
//               blurRadius: 4,
//               offset: const Offset(0, 2),
//             ),
//           ],
//         ),
//         child: Row(
//           mainAxisSize: MainAxisSize.min,
//           children: List.generate(3, (i) {
//             return AnimatedBuilder(
//               animation: _animations[i],
//               builder: (context, _) {
//                 return Container(
//                   margin: const EdgeInsets.symmetric(horizontal: 3),
//                   child: Opacity(
//                     opacity: _animations[i].value,
//                     child: Transform.translate(
//                       offset: Offset(0, -3 * (_animations[i].value - 0.65)),
//                       child: Container(
//                         width: 7,
//                         height: 7,
//                         decoration: BoxDecoration(
//                           color: widget.isManager
//                               ? Colors.grey.shade500
//                               : Colors.white,
//                           shape: BoxShape.circle,
//                         ),
//                       ),
//                     ),
//                   ),
//                 );
//               },
//             );
//           }),
//         ),
//       ),
//     );
//   }
// }

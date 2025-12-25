import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:sizer/sizer.dart';

class LoadingTileWidget extends StatelessWidget {
  const LoadingTileWidget({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
       physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 5.w),
        child: Column(
            children: List.generate(
          10,
          (index) => Shimmer.fromColors(
            baseColor: Colors.grey.shade100,
            highlightColor: Colors.grey.shade300,
            child: ListTile(
              leading: const CircleAvatar(),
              title: Container(
                height: 10,
                color: Colors.red,
              ),
              subtitle: Container(
                height: 10,
                color: Colors.red,
              ),
            ),
          ),
        )),
      ),
    );
  }
}

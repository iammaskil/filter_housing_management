import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class LoadingTileWidget extends StatelessWidget {
  const LoadingTileWidget({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
       physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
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

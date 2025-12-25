import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class LoadingImage extends StatelessWidget {
  const LoadingImage({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Container(color: Colors.grey),
    );
  }
}

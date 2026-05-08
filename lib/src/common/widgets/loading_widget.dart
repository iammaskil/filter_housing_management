import 'package:flutter/material.dart';

class LoadingWidget extends StatelessWidget {
  const LoadingWidget({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
        height: double.infinity,
        width: double.infinity,
        color: Colors.black12,
        child: const Stack(
          alignment: Alignment.center,
          children: [
            CircularProgressIndicator(),
          ],
        ),
      );
  }
}


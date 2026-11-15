import 'package:filter_housing_management_app/src/common/widgets/app_paginated_list_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('default paginated list reserves the bottom safe area',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            padding: EdgeInsets.only(bottom: 34),
          ),
          child: Scaffold(
            body: AppPaginatedListView<int>(
              items: const [1],
              itemBuilder: (_, item, __) => Text('$item'),
              isLoading: false,
              isMoreLoading: false,
              hasMore: false,
              onRefresh: () async {},
              onLoadMore: () async {},
            ),
          ),
        ),
      ),
    );

    final listView = tester.widget<ListView>(find.byType(ListView));
    expect(
      listView.padding!.resolve(TextDirection.ltr).bottom,
      66,
    );
  });
}

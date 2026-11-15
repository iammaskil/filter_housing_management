import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:flutter/material.dart';

/// Reusable global pagination wrapper widget.
/// Handles scroll threshold detection, pull-to-refresh, initial loading,
/// bottom infinite-scroll loading spinner, and empty states.
class AppPaginatedListView<T> extends StatefulWidget {
  /// Standard flat list of items (optional if [customItemCount] and [customItemBuilder] are provided).
  final List<T>? items;

  /// Custom item count (for grouped structures like dates). Defaults to [items.length].
  final int? customItemCount;

  /// Builder for flat items: `(context, item, index)`
  final Widget Function(BuildContext context, T item, int index)? itemBuilder;

  /// Custom index builder (for grouped sections): `(context, index)`
  final Widget Function(BuildContext context, int index)? customItemBuilder;

  /// True when the initial page is loading.
  final bool isLoading;

  /// True when loading more items at the bottom.
  final bool isMoreLoading;

  /// True if there are more items to load.
  final bool hasMore;

  /// Called on pull-to-refresh.
  final Future<void> Function() onRefresh;

  /// Called when scrolling near the bottom of the list.
  final Future<void> Function() onLoadMore;

  /// Optional custom empty state widget.
  final Widget Function(BuildContext context)? emptyBuilder;

  /// Optional custom loading widget.
  final Widget Function(BuildContext context)? loadingBuilder;

  /// Scroll padding.
  final EdgeInsetsGeometry? padding;

  /// Scroll physics. Defaults to bouncing scroll physics.
  final ScrollPhysics physics;

  /// Distance from the bottom in pixels to trigger [onLoadMore]. Defaults to 200.
  final double scrollThreshold;

  const AppPaginatedListView({
    super.key,
    this.items,
    this.customItemCount,
    this.itemBuilder,
    this.customItemBuilder,
    required this.isLoading,
    required this.isMoreLoading,
    required this.hasMore,
    required this.onRefresh,
    required this.onLoadMore,
    this.emptyBuilder,
    this.loadingBuilder,
    this.padding,
    this.physics = const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
    this.scrollThreshold = 200,
  });

  @override
  State<AppPaginatedListView<T>> createState() => _AppPaginatedListViewState<T>();
}

class _AppPaginatedListViewState<T> extends State<AppPaginatedListView<T>> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - widget.scrollThreshold &&
        !widget.isMoreLoading &&
        widget.hasMore &&
        !widget.isLoading) {
      widget.onLoadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading) {
      return widget.loadingBuilder?.call(context) ??
          Center(
            child: CircularProgressIndicator(color: AppColors.teal),
          );
    }

    final totalCount = widget.customItemCount ?? (widget.items?.length ?? 0);

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      color: AppColors.teal,
      child: totalCount == 0
          ? (widget.emptyBuilder?.call(context) ??
              ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 120),
                  const Center(child: Text('No items found')),
                ],
              ))
          : ListView.builder(
              controller: _scrollController,
              physics: widget.physics,
              padding: widget.padding ??
                  EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    32 + MediaQuery.paddingOf(context).bottom,
                  ),
              itemCount: totalCount + (widget.isMoreLoading ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == totalCount) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.teal,
                        strokeWidth: 2,
                      ),
                    ),
                  );
                }

                if (widget.customItemBuilder != null) {
                  return widget.customItemBuilder!(context, index);
                }

                if (widget.itemBuilder != null && widget.items != null) {
                  return widget.itemBuilder!(context, widget.items![index], index);
                }

                return const SizedBox.shrink();
              },
            ),
    );
  }
}

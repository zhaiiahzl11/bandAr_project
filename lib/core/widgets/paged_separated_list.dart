import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../utils/page_window.dart';
import 'load_more_button.dart';

/// [ListView.separated] that reveals [pageSize] rows at a time.
class PagedSeparatedList extends StatefulWidget {
  const PagedSeparatedList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.separatorBuilder,
    this.padding,
    this.physics,
    this.headerCount = 0,
    this.pageSize = AppConstants.listPageSize,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final IndexedWidgetBuilder separatorBuilder;
  final EdgeInsetsGeometry? padding;
  final ScrollPhysics? physics;
  final int headerCount;
  final int pageSize;

  @override
  State<PagedSeparatedList> createState() => _PagedSeparatedListState();
}

class _PagedSeparatedListState extends State<PagedSeparatedList> {
  late int _visible = widget.pageSize;

  @override
  void didUpdateWidget(covariant PagedSeparatedList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.itemCount != widget.itemCount &&
        widget.itemCount <= widget.pageSize) {
      _visible = widget.pageSize;
    }
  }

  @override
  Widget build(BuildContext context) {
    final int shown = PageWindow.shownCount(
      widget.itemCount,
      _visible,
      pageSize: widget.pageSize,
    );
    final bool hasMore = PageWindow.hasMore(
      widget.itemCount,
      _visible,
      pageSize: widget.pageSize,
    );
    final int dataCount = shown + (hasMore ? 1 : 0);
    return ListView.separated(
      physics: widget.physics,
      padding: widget.padding,
      itemCount: dataCount + widget.headerCount,
      separatorBuilder: widget.separatorBuilder,
      itemBuilder: (BuildContext context, int index) {
        if (index < widget.headerCount) {
          return widget.itemBuilder(context, index);
        }
        final int dataIndex = index - widget.headerCount;
        if (hasMore && dataIndex == shown) {
          return LoadMoreButton(
            remaining: widget.itemCount - shown,
            onPressed: () {
              setState(() {
                _visible = PageWindow.next(_visible, pageSize: widget.pageSize);
              });
            },
          );
        }
        return widget.itemBuilder(context, index);
      },
    );
  }
}

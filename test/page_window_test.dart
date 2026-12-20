import 'package:bandar_project/core/constants/app_constants.dart';
import 'package:bandar_project/core/utils/page_window.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('page window reveals the first page and then more', () {
    final List<int> items = List<int>.generate(45, (int i) => i);
    expect(PageWindow.take(items, AppConstants.listPageSize).length, 20);
    expect(PageWindow.hasMore(items.length, AppConstants.listPageSize), isTrue);
    final int next = PageWindow.next(AppConstants.listPageSize);
    expect(PageWindow.take(items, next).length, 40);
    expect(PageWindow.take(items, PageWindow.next(next)).length, 45);
    expect(PageWindow.hasMore(items.length, PageWindow.next(next)), isFalse);
  });

  test('short lists do not need load more', () {
    expect(PageWindow.hasMore(3, AppConstants.listPageSize), isFalse);
    expect(PageWindow.shownCount(3, AppConstants.listPageSize), 3);
  });
}

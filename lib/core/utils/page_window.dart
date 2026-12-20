import '../constants/app_constants.dart';

/// Client-side page window for long lists that still need full in-memory data
/// for filters, stats, or reminder sync.
abstract final class PageWindow {
  static int clampVisible(
    int visible, {
    int pageSize = AppConstants.listPageSize,
  }) {
    if (visible < pageSize) return pageSize;
    return visible;
  }

  static List<T> take<T>(
    List<T> items,
    int visible, {
    int pageSize = AppConstants.listPageSize,
  }) {
    final int count = clampVisible(visible, pageSize: pageSize);
    if (items.length <= count) return items;
    return items.sublist(0, count);
  }

  static bool hasMore(
    int total,
    int visible, {
    int pageSize = AppConstants.listPageSize,
  }) {
    return total > clampVisible(visible, pageSize: pageSize);
  }

  static int next(int visible, {int pageSize = AppConstants.listPageSize}) {
    return clampVisible(visible, pageSize: pageSize) + pageSize;
  }

  static int shownCount(
    int total,
    int visible, {
    int pageSize = AppConstants.listPageSize,
  }) {
    final int count = clampVisible(visible, pageSize: pageSize);
    return total < count ? total : count;
  }
}

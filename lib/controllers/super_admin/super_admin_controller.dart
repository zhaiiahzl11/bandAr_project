import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/auth_exceptions.dart';
import '../../core/utils/studio_analytics.dart';
import '../../models/audit_log_model.dart';
import '../../models/booking_model.dart';
import '../../models/dispute_model.dart';
import '../../models/platform_report_model.dart';
import '../../models/platform_settings_model.dart';
import '../../models/review_model.dart';
import '../../models/review_report_model.dart';
import '../../models/studio_model.dart';
import '../../models/user_model.dart';
import '../../repositories/audit_repository.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/booking_repository.dart';
import '../../repositories/dispute_repository.dart';
import '../../repositories/platform_repository.dart';
import '../../repositories/review_repository.dart';
import '../../repositories/studio_repository.dart';
import '../../repositories/user_repository.dart';

class SuperAdminController extends ChangeNotifier {
  SuperAdminController({
    AuthRepository? authRepository,
    UserRepository? userRepository,
    StudioRepository? studioRepository,
    BookingRepository? bookingRepository,
    PlatformRepository? platformRepository,
    DisputeRepository? disputeRepository,
    ReviewRepository? reviewRepository,
    AuditRepository? auditRepository,
  }) : _auth = authRepository ?? AuthRepository(),
       _users = userRepository ?? UserRepository(),
       _studios = studioRepository ?? StudioRepository(),
       _bookings = bookingRepository ?? BookingRepository(),
       _platform = platformRepository ?? PlatformRepository(),
       _disputes = disputeRepository ?? DisputeRepository(),
       _reviews = reviewRepository ?? ReviewRepository(),
       _audit = auditRepository ?? AuditRepository();

  final AuthRepository _auth;
  final UserRepository _users;
  final StudioRepository _studios;
  final BookingRepository _bookings;
  final PlatformRepository _platform;
  final DisputeRepository _disputes;
  final ReviewRepository _reviews;
  final AuditRepository _audit;

  StreamSubscription<List<StudioModel>>? _studioSub;
  StreamSubscription<List<UserModel>>? _userSub;
  StreamSubscription<List<BookingModel>>? _bookingSub;
  StreamSubscription<PlatformSettingsModel>? _settingsSub;
  StreamSubscription<List<DisputeModel>>? _disputeSub;
  StreamSubscription<List<ReviewReportModel>>? _reportSub;
  StreamSubscription<List<AuditLogModel>>? _auditSub;

  bool isLoading = true;
  bool isSubmitting = false;
  String? errorMessage;
  String? infoMessage;

  List<StudioModel> studios = <StudioModel>[];
  List<UserModel> users = <UserModel>[];
  List<BookingModel> bookings = <BookingModel>[];
  PlatformSettingsModel settings = PlatformSettingsModel.empty();
  PlatformReportModel? report;
  List<DisputeModel> disputes = <DisputeModel>[];
  List<ReviewReportModel> reviewReports = <ReviewReportModel>[];
  List<AuditLogModel> auditLogs = <AuditLogModel>[];

  String studioFilter = StudioStatus.pending;
  String userRoleFilter = 'all';
  String userStatusFilter = 'all';
  String userSearch = '';

  bool _watching = false;

  List<StudioModel> get pendingStudios => studios
      .where((StudioModel s) => s.status == StudioStatus.pending)
      .toList();

  List<StudioModel> get filteredStudios {
    Iterable<StudioModel> list = studios;
    if (studioFilter != 'all') {
      list = list.where((StudioModel s) => s.status == studioFilter);
    }
    return list.toList();
  }

  List<UserModel> get filteredUsers {
    final String query = userSearch.trim().toLowerCase();
    return users.where((UserModel user) {
      if (userRoleFilter != 'all' && user.role != userRoleFilter) {
        return false;
      }
      if (userStatusFilter != 'all' && user.status != userStatusFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return user.name.toLowerCase().contains(query) ||
          user.email.toLowerCase().contains(query) ||
          user.mobileNumber.contains(query);
    }).toList();
  }

  PlatformDashboardStats get dashboardStats {
    return PlatformDashboardStats(
      pendingStudios: studios
          .where((StudioModel s) => s.status == StudioStatus.pending)
          .length,
      approvedStudios: studios
          .where((StudioModel s) => s.status == StudioStatus.approved)
          .length,
      suspendedStudios: studios
          .where((StudioModel s) => s.status == StudioStatus.suspended)
          .length,
      activeMusicians: users
          .where(
            (UserModel u) =>
                u.role == UserRoles.musician &&
                u.status == AccountStatus.active,
          )
          .length,
      activeOwners: users
          .where(
            (UserModel u) =>
                u.role == UserRoles.admin && u.status == AccountStatus.active,
          )
          .length,
      confirmedBookings: bookings
          .where(
            (BookingModel b) =>
                b.status == BookingStatus.confirmed ||
                b.status == BookingStatus.completed,
          )
          .length,
      openDisputes: disputes.where((DisputeModel d) => d.isOpen).length,
      openReviewReports: reviewReports
          .where((ReviewReportModel r) => r.isOpen)
          .length,
      bannedUsers: users
          .where((UserModel u) => u.status == AccountStatus.banned)
          .length,
      verifiedRevenue: bookings.fold<double>(
        0,
        (double sum, BookingModel booking) =>
            sum + StudioAnalytics.verifiedAmount(booking),
      ),
    );
  }

  List<DisputeModel> get openDisputes =>
      disputes.where((DisputeModel d) => d.isOpen).toList();

  List<ReviewReportModel> get openReviewReports =>
      reviewReports.where((ReviewReportModel r) => r.isOpen).toList();

  void startWatching({bool showLoading = true}) {
    if (_watching) return;
    _watching = true;
    if (showLoading) {
      isLoading = true;
      notifyListeners();
    }

    _studioSub = _studios.watchAllStudios().listen((List<StudioModel> values) {
      studios = values;
      _markReady();
    }, onError: _onStreamError);

    _userSub = _users.watchAllUsers().listen((List<UserModel> values) {
      users = values;
      _markReady();
    }, onError: _onStreamError);

    _bookingSub = _bookings.watchAllBookings().listen((
      List<BookingModel> values,
    ) {
      bookings = values;
      _markReady();
    }, onError: _onStreamError);

    _settingsSub = _platform.watchSettings().listen((
      PlatformSettingsModel value,
    ) {
      settings = value;
      _markReady();
    }, onError: _onStreamError);

    _disputeSub = _disputes.watchAll().listen((List<DisputeModel> values) {
      disputes = values;
      _markReady();
    }, onError: _onStreamError);

    _reportSub = _reviews.watchReports().listen((
      List<ReviewReportModel> values,
    ) {
      reviewReports = values;
      _markReady();
    }, onError: _onStreamError);

    _auditSub = _audit.watchRecent().listen((List<AuditLogModel> values) {
      auditLogs = values;
      _markReady();
    }, onError: _onStreamError);
  }

  Future<void> refresh() async {
    _studioSub?.cancel();
    _userSub?.cancel();
    _bookingSub?.cancel();
    _settingsSub?.cancel();
    _disputeSub?.cancel();
    _reportSub?.cancel();
    _auditSub?.cancel();
    _studioSub = null;
    _userSub = null;
    _bookingSub = null;
    _settingsSub = null;
    _disputeSub = null;
    _reportSub = null;
    _auditSub = null;
    _watching = false;
    startWatching(showLoading: false);
  }

  void stopWatching() {
    _studioSub?.cancel();
    _userSub?.cancel();
    _bookingSub?.cancel();
    _settingsSub?.cancel();
    _disputeSub?.cancel();
    _reportSub?.cancel();
    _auditSub?.cancel();
    _studioSub = null;
    _userSub = null;
    _bookingSub = null;
    _settingsSub = null;
    _disputeSub = null;
    _reportSub = null;
    _auditSub = null;
    _watching = false;
    studios = <StudioModel>[];
    users = <UserModel>[];
    bookings = <BookingModel>[];
    disputes = <DisputeModel>[];
    reviewReports = <ReviewReportModel>[];
    auditLogs = <AuditLogModel>[];
    report = null;
    isLoading = true;
    errorMessage = null;
    infoMessage = null;
  }

  void setStudioFilter(String filter) {
    studioFilter = filter;
    notifyListeners();
  }

  void setUserRoleFilter(String filter) {
    userRoleFilter = filter;
    notifyListeners();
  }

  void setUserStatusFilter(String filter) {
    userStatusFilter = filter;
    notifyListeners();
  }

  void setUserSearch(String value) {
    userSearch = value;
    notifyListeners();
  }

  void clearMessages() {
    if (errorMessage == null && infoMessage == null) return;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
  }

  Future<bool> approveStudio({
    required UserModel actor,
    required StudioModel studio,
  }) {
    return _setStudioStatus(
      actor: actor,
      studio: studio,
      status: StudioStatus.approved,
      successMessage: '${studio.name} approved.',
    );
  }

  Future<bool> rejectStudio({
    required UserModel actor,
    required StudioModel studio,
    required String reason,
  }) {
    if (reason.trim().isEmpty) {
      errorMessage = 'A rejection reason is required.';
      notifyListeners();
      return Future<bool>.value(false);
    }
    return _setStudioStatus(
      actor: actor,
      studio: studio,
      status: StudioStatus.rejected,
      reason: reason.trim(),
      successMessage: '${studio.name} rejected.',
    );
  }

  Future<bool> suspendStudio({
    required UserModel actor,
    required StudioModel studio,
    required String reason,
  }) {
    if (reason.trim().isEmpty) {
      errorMessage = 'A suspension reason is required.';
      notifyListeners();
      return Future<bool>.value(false);
    }
    return _setStudioStatus(
      actor: actor,
      studio: studio,
      status: StudioStatus.suspended,
      reason: reason.trim(),
      successMessage: '${studio.name} suspended.',
    );
  }

  Future<bool> reactivateStudio({
    required UserModel actor,
    required StudioModel studio,
  }) {
    return _setStudioStatus(
      actor: actor,
      studio: studio,
      status: StudioStatus.approved,
      successMessage: '${studio.name} reactivated.',
    );
  }

  Future<bool> provisionAccount({
    required UserModel actor,
    required String name,
    required String email,
    required String mobileNumber,
    required String temporaryPassword,
    required String role,
  }) {
    return _runAction(() async {
      await _auth.provisionSecureAccount(
        actor: actor,
        name: name,
        email: email,
        mobileNumber: mobileNumber,
        temporaryPassword: temporaryPassword,
        role: role,
      );
      infoMessage = role == UserRoles.superAdmin
          ? 'Super Admin account provisioned.'
          : 'Studio owner account provisioned.';
    });
  }

  Future<bool> suspendUser({
    required UserModel actor,
    required UserModel user,
    required String reason,
  }) {
    if (reason.trim().isEmpty) {
      errorMessage = 'A suspension reason is required.';
      notifyListeners();
      return Future<bool>.value(false);
    }
    return _runAction(() async {
      await _auth.setUserAccountStatus(
        actor: actor,
        targetUid: user.uid,
        status: AccountStatus.suspended,
        reason: reason.trim(),
      );
      infoMessage = '${user.name} suspended.';
    });
  }

  Future<bool> banUser({
    required UserModel actor,
    required UserModel user,
    required String reason,
  }) {
    if (reason.trim().isEmpty) {
      errorMessage = 'A ban reason is required.';
      notifyListeners();
      return Future<bool>.value(false);
    }
    return _runAction(() async {
      await _auth.setUserAccountStatus(
        actor: actor,
        targetUid: user.uid,
        status: AccountStatus.banned,
        reason: reason.trim(),
      );
      infoMessage = '${user.name} banned.';
    });
  }

  Future<bool> resolveDispute({
    required UserModel actor,
    required DisputeModel dispute,
    required String status,
    required String resolution,
  }) {
    return _runAction(() async {
      await _disputes.resolve(
        actor: actor,
        dispute: dispute,
        status: status,
        resolution: resolution,
      );
      infoMessage = status == DisputeStatus.resolved
          ? 'Dispute resolved.'
          : 'Dispute dismissed.';
    });
  }

  Future<ReviewModel?> reviewForReport(ReviewReportModel report) {
    return _reviews.getForBooking(report.reviewId);
  }

  Future<bool> moderateReview({
    required UserModel actor,
    required ReviewModel review,
    required String action,
  }) {
    return _runAction(() async {
      await _reviews.moderate(actor: actor, review: review, action: action);
      infoMessage = action == 'hide'
          ? 'Review hidden.'
          : action == 'restore'
          ? 'Review restored.'
          : 'Reports dismissed.';
    });
  }

  Future<bool> reactivateUser({
    required UserModel actor,
    required UserModel user,
  }) {
    return _runAction(() async {
      await _auth.setUserAccountStatus(
        actor: actor,
        targetUid: user.uid,
        status: AccountStatus.active,
      );
      infoMessage = '${user.name} reactivated.';
    });
  }

  Future<bool> savePlatformFee({required double percent, String? actorUid}) {
    return _runAction(() async {
      settings = await _platform.saveSettings(
        settings.copyWith(platformFeePercent: percent),
        actorUid: actorUid,
        auditType: 'updatePlatformFee',
      );
      infoMessage = 'Platform fee updated.';
    });
  }

  Future<bool> addCity(String city, {String? actorUid}) {
    final String value = city.trim();
    if (value.isEmpty) {
      errorMessage = 'City name is required.';
      notifyListeners();
      return Future<bool>.value(false);
    }
    final List<String> next = List<String>.from(settings.cities);
    if (next.any((String c) => c.toLowerCase() == value.toLowerCase())) {
      errorMessage = 'That city is already listed.';
      notifyListeners();
      return Future<bool>.value(false);
    }
    next.add(value);
    return _runAction(() async {
      settings = await _platform.saveSettings(
        settings.copyWith(cities: next),
        actorUid: actorUid,
        auditType: 'addPlatformCity',
      );
      infoMessage = '$value added.';
    });
  }

  Future<bool> removeCity(String city, {String? actorUid}) {
    final List<String> next = List<String>.from(settings.cities)
      ..removeWhere((String c) => c == city);
    return _runAction(() async {
      settings = await _platform.saveSettings(
        settings.copyWith(cities: next),
        actorUid: actorUid,
        auditType: 'removePlatformCity',
      );
      infoMessage = '$city removed.';
    });
  }

  Future<bool> loadReport({required DateTime start, required DateTime end}) {
    if (!end.isAfter(start) && !_isSameDate(start, end)) {
      errorMessage = 'End date must be on or after the start date.';
      notifyListeners();
      return Future<bool>.value(false);
    }
    final DateTime rangeStart = DateTime(start.year, start.month, start.day);
    final DateTime rangeEnd = DateTime(
      end.year,
      end.month,
      end.day,
    ).add(const Duration(days: 1));

    return _runAction(() async {
      final List<BookingModel> rangeBookings = await _bookings
          .getPlatformBookingsInRange(start: rangeStart, end: rangeEnd);

      final List<BookingModel> paid = rangeBookings
          .where(
            (BookingModel b) =>
                b.status == BookingStatus.confirmed ||
                b.status == BookingStatus.completed,
          )
          .toList();

      final Map<String, StudioReportLine> byStudio =
          <String, StudioReportLine>{};
      double amountPaid = 0;
      double feeTotal = 0;

      for (final BookingModel booking in paid) {
        amountPaid += booking.total;
        feeTotal += booking.platformFee;
        final StudioReportLine? existing = byStudio[booking.studioId];
        if (existing == null) {
          byStudio[booking.studioId] = StudioReportLine(
            studioId: booking.studioId,
            studioName: booking.studioName,
            bookingCount: 1,
            amountPaid: booking.total,
            platformFee: booking.platformFee,
          );
        } else {
          byStudio[booking.studioId] = StudioReportLine(
            studioId: existing.studioId,
            studioName: existing.studioName,
            bookingCount: existing.bookingCount + 1,
            amountPaid: existing.amountPaid + booking.total,
            platformFee: existing.platformFee + booking.platformFee,
          );
        }
      }

      report = PlatformReportModel(
        start: rangeStart,
        end: rangeEnd.subtract(const Duration(days: 1)),
        approvedStudios: studios
            .where((StudioModel s) => s.status == StudioStatus.approved)
            .length,
        activeMusicians: users
            .where(
              (UserModel u) =>
                  u.role == UserRoles.musician &&
                  u.status == AccountStatus.active,
            )
            .length,
        confirmedBookings: paid.length,
        amountPaid: amountPaid,
        platformFeeTotal: feeTotal,
        bookingsByStudio: byStudio,
      );
      infoMessage = 'Report generated.';
    });
  }

  Future<bool> _setStudioStatus({
    required UserModel actor,
    required StudioModel studio,
    required String status,
    String? reason,
    required String successMessage,
  }) {
    if (!actor.isSuperAdmin || !actor.isActive) {
      errorMessage = 'Only an active Super Admin can manage studios.';
      notifyListeners();
      return Future<bool>.value(false);
    }

    return _runAction(() async {
      await _studios.setStudioStatus(
        studioId: studio.id,
        status: status,
        reason: reason,
        actorUid: actor.uid,
      );
      infoMessage = successMessage;
    });
  }

  Future<bool> _runAction(Future<void> Function() action) async {
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on AuthFailure catch (error) {
      errorMessage = error.message;
      return false;
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  void _markReady() {
    if (!isLoading) {
      notifyListeners();
      return;
    }
    isLoading = false;
    errorMessage = null;
    notifyListeners();
  }

  void _onStreamError(Object error) {
    errorMessage = AuthExceptionMapper.messageOf(error);
    isLoading = false;
    notifyListeners();
  }

  bool _isSameDate(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  void dispose() {
    _studioSub?.cancel();
    _userSub?.cancel();
    _bookingSub?.cancel();
    _settingsSub?.cancel();
    _disputeSub?.cancel();
    _reportSub?.cancel();
    _auditSub?.cancel();
    super.dispose();
  }
}

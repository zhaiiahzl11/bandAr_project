import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/auth_exceptions.dart';
import '../../core/utils/studio_analytics.dart';
import '../../models/booking_model.dart';
import '../../models/payment_model.dart';
import '../../models/room_model.dart';
import '../../models/studio_model.dart';
import '../../models/studio_report_model.dart';
import '../../repositories/booking_repository.dart';
import '../../repositories/notification_repository.dart';
import '../../repositories/payment_repository.dart';

class AdminBookingController extends ChangeNotifier {
  AdminBookingController({
    BookingRepository? bookingRepository,
    PaymentRepository? paymentRepository,
    NotificationRepository? notificationRepository,
  }) : _bookings = bookingRepository ?? BookingRepository(),
       _payments = paymentRepository ?? PaymentRepository(),
       _notifications = notificationRepository ?? NotificationRepository();

  final BookingRepository _bookings;
  final PaymentRepository _payments;
  final NotificationRepository _notifications;
  StreamSubscription<List<BookingModel>>? _sub;

  bool isLoading = true;
  bool isSubmitting = false;
  String? errorMessage;
  String? infoMessage;
  List<BookingModel> bookings = <BookingModel>[];
  StudioReportModel? report;

  String? _ownerId;

  List<BookingModel> get pendingPayments {
    return bookings
        .where(
          (BookingModel b) =>
              b.status == BookingStatus.pendingVerification ||
              b.status == BookingStatus.requested,
        )
        .toList();
  }

  List<BookingModel> get todaySessions {
    final DateTime now = DateTime.now();
    final DateTime start = DateTime(now.year, now.month, now.day);
    final DateTime end = start.add(const Duration(days: 1));
    return bookings
        .where(
          (BookingModel b) =>
              (b.status == BookingStatus.confirmed ||
                  b.status == BookingStatus.completed) &&
              !b.startAt.isBefore(start) &&
              b.startAt.isBefore(end),
        )
        .toList();
  }

  List<BookingModel> get upcoming {
    final DateTime now = DateTime.now();
    return bookings
        .where(
          (BookingModel b) =>
              b.status == BookingStatus.confirmed && b.startAt.isAfter(now),
        )
        .toList();
  }

  double get paidAmount {
    return bookings
        .where(
          (BookingModel b) =>
              b.status == BookingStatus.confirmed ||
              b.status == BookingStatus.completed,
        )
        .fold<double>(0, (double sum, BookingModel b) => sum + b.total);
  }

  void watchOwner(String ownerId, {bool showLoading = true}) {
    _ownerId = ownerId;
    if (showLoading) {
      isLoading = true;
      notifyListeners();
    }
    _sub?.cancel();
    _sub = _bookings
        .watchOwnerBookings(ownerId)
        .listen(
          (List<BookingModel> values) {
            bookings = values;
            isLoading = false;
            errorMessage = null;
            notifyListeners();
            unawaited(
              _notifications.syncOwnerSessionReminders(
                ownerId: ownerId,
                bookings: values,
              ),
            );
          },
          onError: (Object error) {
            errorMessage = AuthExceptionMapper.messageOf(error);
            isLoading = false;
            notifyListeners();
          },
        );
  }

  Future<void> refresh() async {
    final String? ownerId = _ownerId;
    if (ownerId == null) return;
    watchOwner(ownerId, showLoading: false);
  }

  Future<PaymentModel?> paymentFor(BookingModel booking) async {
    if (booking.paymentId != null && booking.paymentId!.isNotEmpty) {
      return _payments.getById(booking.paymentId!);
    }
    return _payments.getByBookingId(booking.id);
  }

  Future<bool> approvePayment(BookingModel booking) async {
    if (_ownerId == null) return false;
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      await _payments.approvePayment(booking: booking, ownerId: _ownerId!);
      infoMessage = 'Payment verified. Booking confirmed.';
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

  Future<bool> rejectPayment({
    required BookingModel booking,
    required String reason,
  }) async {
    if (_ownerId == null) return false;
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      await _payments.rejectPayment(
        booking: booking,
        ownerId: _ownerId!,
        reason: reason,
      );
      infoMessage = 'Payment rejected. The time slot is available again.';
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

  Future<bool> recordWalkInCash({
    required StudioModel studio,
    required RoomModel room,
    required String musicianName,
    required DateTime startAt,
    required int hours,
  }) async {
    if (_ownerId == null) return false;
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      await _bookings.createWalkInCashBooking(
        ownerId: _ownerId!,
        studio: studio,
        room: room,
        musicianName: musicianName,
        startAt: startAt,
        hours: hours,
      );
      infoMessage = 'Walk-in cash payment recorded.';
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

  Future<bool> markNoShow(BookingModel booking) async {
    if (_ownerId == null) return false;
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      await _bookings.markNoShow(booking: booking, ownerId: _ownerId!);
      infoMessage = 'Session marked as no-show.';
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

  Future<bool> bulkApprove(List<BookingModel> bookings) async {
    int ok = 0;
    for (final BookingModel booking in bookings) {
      if (booking.status == BookingStatus.pendingVerification) {
        if (await approvePayment(booking)) ok += 1;
      } else if (booking.status == BookingStatus.requested) {
        if (await respondToRequest(booking: booking, action: 'accept')) {
          ok += 1;
        }
      }
    }
    infoMessage = 'Updated $ok booking(s).';
    notifyListeners();
    return ok > 0;
  }

  Future<bool> bulkReject({
    required List<BookingModel> bookings,
    required String reason,
  }) async {
    int ok = 0;
    for (final BookingModel booking in bookings) {
      if (booking.status == BookingStatus.pendingVerification) {
        if (await rejectPayment(booking: booking, reason: reason)) ok += 1;
      } else if (booking.status == BookingStatus.requested) {
        if (await respondToRequest(
          booking: booking,
          action: 'decline',
          reason: reason,
        )) {
          ok += 1;
        }
      }
    }
    infoMessage = 'Updated $ok booking(s).';
    notifyListeners();
    return ok > 0;
  }

  Future<bool> complete(BookingModel booking) async {
    if (_ownerId == null) return false;
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      await _bookings.completeBooking(booking: booking, ownerId: _ownerId!);
      infoMessage = 'Session marked completed.';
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

  Future<bool> respondToRequest({
    required BookingModel booking,
    required String action,
    String reason = '',
  }) async {
    if (_ownerId == null) return false;
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      await _bookings.respondToBookingRequest(
        booking: booking,
        ownerId: _ownerId!,
        action: action,
        reason: reason,
      );
      infoMessage = action == 'accept'
          ? 'Request accepted. The musician can now pay.'
          : 'Request declined. The time slot is available again.';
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

  Future<bool> cancel({
    required BookingModel booking,
    required String reason,
  }) async {
    if (_ownerId == null) return false;
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      await _bookings.cancelBookingByOwner(
        booking: booking,
        ownerId: _ownerId!,
        reason: reason,
      );
      infoMessage = 'Booking cancelled.';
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

  Future<bool> loadReport({
    required DateTime start,
    required DateTime end,
  }) async {
    if (_ownerId == null) return false;
    if (end.isBefore(start)) {
      errorMessage = 'End date must be on or after the start date.';
      notifyListeners();
      return false;
    }

    isSubmitting = true;
    errorMessage = null;
    notifyListeners();
    try {
      final List<BookingModel> range = await _bookings.getOwnerBookingsInRange(
        ownerId: _ownerId!,
        start: DateTime(start.year, start.month, start.day),
        end: DateTime(
          end.year,
          end.month,
          end.day,
        ).add(const Duration(days: 1)),
      );

      report = StudioAnalytics.buildReport(
        start: start,
        end: end,
        bookings: range,
      );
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

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

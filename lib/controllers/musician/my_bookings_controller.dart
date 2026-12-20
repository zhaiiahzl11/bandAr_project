import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/utils/auth_exceptions.dart';
import '../../core/utils/date_time_utils.dart';
import '../../models/booking_model.dart';
import '../../models/payment_model.dart';
import '../../models/room_model.dart';
import '../../models/studio_model.dart';
import '../../models/user_model.dart';
import '../../repositories/booking_repository.dart';
import '../../repositories/notification_repository.dart';
import '../../repositories/payment_repository.dart';
import '../../repositories/review_repository.dart';
import '../../repositories/studio_repository.dart';

class MyBookingsController extends ChangeNotifier {
  MyBookingsController({
    BookingRepository? bookingRepository,
    PaymentRepository? paymentRepository,
    StudioRepository? studioRepository,
    ReviewRepository? reviewRepository,
    NotificationRepository? notificationRepository,
  }) : _bookings = bookingRepository ?? BookingRepository(),
       _payments = paymentRepository ?? PaymentRepository(),
       _studios = studioRepository ?? StudioRepository(),
       _reviews = reviewRepository ?? ReviewRepository(),
       _notifications = notificationRepository ?? NotificationRepository();

  final BookingRepository _bookings;
  final PaymentRepository _payments;
  final StudioRepository _studios;
  final ReviewRepository _reviews;
  final NotificationRepository _notifications;

  StreamSubscription<List<BookingModel>>? _sub;
  bool isLoading = true;
  bool isSubmitting = false;
  String? errorMessage;
  String? infoMessage;
  List<BookingModel> bookings = <BookingModel>[];
  BookingModel? selected;
  PaymentModel? payment;
  StudioModel? studio;
  bool hasExistingReview = false;
  String? _musicianId;

  List<BookingModel> get upcoming =>
      bookings.where((BookingModel b) => !b.isPast).toList();

  List<BookingModel> get past =>
      bookings.where((BookingModel b) => b.isPast).toList();

  void watch(String musicianId, {bool showLoading = true}) {
    _musicianId = musicianId;
    if (showLoading) {
      isLoading = true;
      notifyListeners();
    }
    _sub?.cancel();
    _sub = _bookings
        .watchMusicianBookings(musicianId)
        .listen(
          (List<BookingModel> values) {
            bookings = values;
            isLoading = false;
            errorMessage = null;
            notifyListeners();
            unawaited(
              _notifications.syncSessionReminders(
                musicianId: musicianId,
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
    final String? musicianId = _musicianId;
    if (musicianId == null) return;
    watch(musicianId, showLoading: false);
  }

  Future<void> loadDetail(String bookingId) async {
    isLoading = true;
    errorMessage = null;
    payment = null;
    studio = null;
    notifyListeners();
    try {
      selected = await _bookings.getById(bookingId);
      if (selected == null) {
        throw AuthFailure('Booking not found.');
      }
      payment = await _payments.getByBookingId(bookingId);
      hasExistingReview = await hasReview(bookingId);
      try {
        studio = await _studios.getStudioById(selected!.studioId);
      } catch (_) {
        studio = null;
      }
    } on AuthFailure catch (error) {
      errorMessage = error.message;
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> cancel({
    required BookingModel booking,
    required String reason,
  }) async {
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      final StudioModel? studio = await _studios.getStudioById(
        booking.studioId,
      );
      if (studio == null) {
        throw AuthFailure('Studio details were not found.');
      }
      selected = await _bookings.cancelBooking(
        booking: booking,
        studio: studio,
        reason: reason,
      );
      infoMessage = selected!.refundAmount > 0
          ? 'Booking cancelled. Refund: ₱${selected!.refundAmount.toStringAsFixed(2)}'
          : 'Booking cancelled. No refund applies under the studio policy.';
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

  Future<bool> reschedule({
    required BookingModel booking,
    required DateTime newStartAt,
    required int hours,
  }) async {
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      final StudioModel? studio = await _studios.getStudioById(
        booking.studioId,
      );
      final RoomModel? room = await _studios.getRoom(
        studioId: booking.studioId,
        roomId: booking.roomId,
      );
      if (studio == null || room == null) {
        throw AuthFailure('Studio or room details were not found.');
      }
      final DateTime wall = DateTimeUtils.studioWallClock(
        newStartAt,
        timeZone: studio.timezone,
      );
      final DateTime snappedStart = DateTimeUtils.studioLocalToUtc(
        year: wall.year,
        month: wall.month,
        day: wall.day,
        hour: wall.hour,
        timeZone: studio.timezone,
      );
      selected = await _bookings.rescheduleBooking(
        booking: booking,
        studio: studio,
        room: room,
        newStartAt: snappedStart,
        hours: hours,
      );
      infoMessage = 'Booking moved successfully.';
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

  Future<bool> submitReview({
    required BookingModel booking,
    required UserModel musician,
    required int rating,
    required String comment,
  }) async {
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      await _reviews.submit(
        musician: musician,
        booking: booking,
        rating: rating,
        comment: comment,
      );
      hasExistingReview = true;
      infoMessage = 'Thanks for reviewing this session.';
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

  Future<bool> hasReview(String bookingId) async {
    try {
      return await _reviews.getForBooking(bookingId) != null;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/firestore_collections.dart';
import '../../core/utils/auth_exceptions.dart';
import '../../models/booking_model.dart';
import '../../models/payment_model.dart';
import '../../repositories/booking_repository.dart';
import '../../repositories/payment_repository.dart';
import '../../repositories/storage_repository.dart';

class PaymentController extends ChangeNotifier {
  PaymentController({
    BookingRepository? bookingRepository,
    PaymentRepository? paymentRepository,
    StorageRepository? storageRepository,
  }) : _bookings = bookingRepository ?? BookingRepository(),
       _payments = paymentRepository ?? PaymentRepository(),
       _storage = storageRepository ?? StorageRepository();

  final BookingRepository _bookings;
  final PaymentRepository _payments;
  final StorageRepository _storage;
  final ImagePicker _picker = ImagePicker();

  bool isLoading = false;
  bool isSubmitting = false;
  String? errorMessage;
  String? infoMessage;
  BookingModel? booking;
  PaymentModel? payment;
  String selectedMethod = PaymentMethod.gcash;
  bool proofStepVisible = false;
  String referenceNumber = '';
  Uint8List? proofBytes;
  String? proofFileName;

  bool get canSubmitProof =>
      PaymentMethod.isOnline(selectedMethod) &&
      referenceNumber.trim().length >= 4 &&
      proofBytes != null &&
      proofBytes!.isNotEmpty;

  Future<void> load(String bookingId) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      booking = await _bookings.getById(bookingId);
      if (booking == null) {
        throw AuthFailure('Booking not found.');
      }
      payment = await _payments.getByBookingId(bookingId);
      final String? previousMethod = booking!.paymentMethod ?? payment?.method;
      if (previousMethod == PaymentMethod.maya) {
        selectedMethod = PaymentMethod.maya;
      } else {
        selectedMethod = PaymentMethod.gcash;
      }
      proofStepVisible = booking!.status == BookingStatus.paymentRejected;
    } on AuthFailure catch (error) {
      errorMessage = error.message;
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void setMethod(String method) {
    if (!PaymentMethod.isOnline(method)) return;
    selectedMethod = method;
    notifyListeners();
  }

  void beginProofStep() {
    if (!PaymentMethod.isOnline(selectedMethod)) {
      errorMessage = 'Choose GCash or Maya to pay online.';
      notifyListeners();
      return;
    }
    proofStepVisible = true;
    errorMessage = null;
    notifyListeners();
  }

  void setReference(String value) {
    referenceNumber = value;
    notifyListeners();
  }

  Future<void> pickProof() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null) return;
      proofBytes = await file.readAsBytes();
      proofFileName = file.name;
      errorMessage = null;
      notifyListeners();
    } catch (error) {
      errorMessage = 'Could not open the payment screenshot.';
      notifyListeners();
    }
  }

  /// Uploads proof and leaves the payment pending admin verification.
  Future<bool> submitProof() async {
    if (booking == null) return false;
    if (!canSubmitProof) {
      errorMessage =
          'Enter the reference number and upload the payment screenshot.';
      notifyListeners();
      return false;
    }
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      final String proofUrl = await _storage.uploadPaymentProof(
        musicianId: booking!.musicianId,
        bookingId: booking!.id,
        bytes: proofBytes!,
        filename: proofFileName ?? 'payment-proof.jpg',
      );
      payment = await _payments.submitOnlinePayment(
        booking: booking!,
        method: selectedMethod,
        referenceNumber: referenceNumber,
        proofUrl: proofUrl,
      );
      booking = await _bookings.getById(booking!.id);
      infoMessage = 'Payment submitted. Status: Pending Verification. The studio will review your proof before confirming payment.';
      return payment?.isPendingVerification == true;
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
}

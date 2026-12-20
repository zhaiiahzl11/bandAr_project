import 'package:flutter/material.dart';

import '../../../core/design_system/feedback/dialog_service.dart';

Future<void> showBookingSubmittedDialog(BuildContext context) {
  return DialogService.success(
    context: context,
    title: 'Booking submitted',
    message: 'Your booking has been successfully submitted and is now Pending Verification. Please wait for the studio owner to verify your payment and approve your booking.',
  );
}

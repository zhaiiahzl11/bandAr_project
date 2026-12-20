import 'package:flutter/material.dart';

import '../../../controllers/musician/payment_controller.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/firestore_collections.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_network_image.dart';
import '../../../models/booking_model.dart';
import 'musician_ui.dart';

class OnlinePaymentForm extends StatelessWidget {
  const OnlinePaymentForm({
    super.key,
    required this.controller,
    required this.booking,
  });

  final PaymentController controller;
  final BookingModel booking;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final BandArColors colors = context.bandar;

    if (booking.status == BookingStatus.pendingVerification) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Pending Verification', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Waiting for the studio to review your payment.',
            style: textTheme.bodySmall,
          ),
          if (booking.paymentMethod != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text('Method: ${PaymentMethod.label(booking.paymentMethod!)}'),
          ],
          if (booking.paymentReference != null)
            Text('Reference: ${booking.paymentReference}'),
          if (booking.paymentProofUrl != null) ...[
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              child: AppNetworkImage(
                url: booking.paymentProofUrl!,
                height: AppSpacing.proofPreview,
                width: double.infinity,
                errorLabel: 'Screenshot uploaded',
              ),
            ),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (booking.status == BookingStatus.paymentRejected) ...[
          Text(
            booking.paymentRejectionReason == null ||
                    booking.paymentRejectionReason!.trim().isEmpty
                ? 'Payment was rejected. Submit a corrected reference and screenshot.'
                : booking.paymentRejectionReason!,
            style: textTheme.bodySmall?.copyWith(color: AppColors.danger),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        const MusicianSectionLabel('Payment method'),
        _methodTile(context, value: PaymentMethod.gcash, label: 'GCash'),
        const MusicianHairline(),
        _methodTile(context, value: PaymentMethod.maya, label: 'Maya'),
        if (controller.proofStepVisible) ...[
          const SizedBox(height: AppSpacing.lg),
          const MusicianSectionLabel('Payment proof'),
          TextFormField(
            key: ValueKey<String>('ref-${booking.id}-${booking.status}'),
            initialValue: controller.referenceNumber,
            decoration: const InputDecoration(labelText: 'Reference number'),
            textInputAction: TextInputAction.done,
            onChanged: controller.setReference,
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: controller.isSubmitting ? null : controller.pickProof,
            icon: const Icon(Icons.upload_file_rounded),
            label: Text(
              controller.proofBytes == null
                  ? 'Upload screenshot'
                  : 'Replace screenshot',
            ),
          ),
          if (controller.proofBytes != null) ...[
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              child: Image.memory(
                controller.proofBytes!,
                height: AppSpacing.proofPreview,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            if (controller.proofFileName != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  controller.proofFileName!,
                  style: textTheme.bodySmall?.copyWith(color: colors.muted),
                ),
              ),
          ],
        ],
      ],
    );
  }

  Widget _methodTile(
    BuildContext context, {
    required String value,
    required String label,
  }) {
    final bool selected = controller.selectedMethod == value;
    final TextTheme textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: controller.isSubmitting ? null : () => controller.setMethod(value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? AppColors.orange : context.bandar.muted,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(label, style: textTheme.titleSmall)),
          ],
        ),
      ),
    );
  }
}

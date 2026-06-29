import 'package:flutter/material.dart';
import 'package:get/get.dart';

const Color kFeedbackNavy = Color(0xFF061F5C);
const Color kFeedbackBlue = Color(0xFF1565C0);

enum AppFeedbackType { success, error, warning, info }

Color _feedbackColor(AppFeedbackType type) {
  switch (type) {
    case AppFeedbackType.success:
      return const Color(0xFF16A34A);
    case AppFeedbackType.error:
      return const Color(0xFFDC2626);
    case AppFeedbackType.warning:
      return const Color(0xFFF59E0B);
    case AppFeedbackType.info:
      return kFeedbackBlue;
  }
}

IconData _feedbackIcon(AppFeedbackType type) {
  switch (type) {
    case AppFeedbackType.success:
      return Icons.check_circle_outline;
    case AppFeedbackType.error:
      return Icons.error_outline;
    case AppFeedbackType.warning:
      return Icons.warning_amber_rounded;
    case AppFeedbackType.info:
      return Icons.info_outline;
  }
}

void showAppSnack(
  String title,
  String message, {
  AppFeedbackType type = AppFeedbackType.info,
}) {
  final color = _feedbackColor(type);
  Get.snackbar(
    title,
    message,
    snackPosition: SnackPosition.BOTTOM,
    margin: const EdgeInsets.all(16),
    borderRadius: 14,
    backgroundColor: Colors.white,
    colorText: kFeedbackNavy,
    icon: Icon(_feedbackIcon(type), color: color),
    borderColor: color.withOpacity(0.18),
    borderWidth: 1,
    boxShadows: [
      BoxShadow(
        color: Colors.black.withOpacity(0.10),
        blurRadius: 20,
        offset: const Offset(0, 8),
      ),
    ],
    duration: const Duration(seconds: 3),
  );
}

Future<void> showAppSuccessDialog(
  BuildContext context, {
  required String title,
  required String message,
  String buttonText = 'OK',
}) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
      contentPadding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      title: Row(
        children: [
          Icon(Icons.check_circle_outline, color: _feedbackColor(AppFeedbackType.success)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, color: kFeedbackNavy),
            ),
          ),
        ],
      ),
      content: Text(
        message,
        style: const TextStyle(color: Color(0xFF4B5563), height: 1.45),
      ),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF16A34A),
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: Text(buttonText, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
}

Future<bool> showAppConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String cancelText = 'Batal',
  String confirmText = 'Ya',
  bool danger = false,
}) async {
  final confirmColor = danger ? const Color(0xFFDC2626) : kFeedbackBlue;
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
      contentPadding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.bold, color: kFeedbackNavy),
      ),
      content: Text(
        message,
        style: const TextStyle(color: Color(0xFF4B5563), height: 1.45),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancelText, style: const TextStyle(color: Color(0xFF6B7280))),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: confirmColor,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: Text(confirmText, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  return result == true;
}

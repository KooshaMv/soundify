import 'package:material_ui/material_ui.dart';

import 'package:soundify/core/theme.dart';

/// Shared view states: idle / loading / empty / error / done, plus
/// the matching placeholder widgets.
enum ViewState { idle, loading, empty, error, done }

/// Error state with a retry button, shared across screens.
class ErrorBox extends StatelessWidget {
  const ErrorBox({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded,
                size: 44, color: AppColors.darkMuted),
            const SizedBox(height: 12),
            Text(message,
                style:
                    const TextStyle(color: AppColors.darkMuted, fontSize: 14)),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded,
                  color: AppColors.accent),
              label: const Text('تلاش مجدد'),
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyBox extends StatelessWidget {
  const EmptyBox({super.key, required this.text, this.icon = Icons.music_note_rounded});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: AppColors.darkMuted),
            const SizedBox(height: 12),
            Text(text,
                style:
                    const TextStyle(color: AppColors.darkMuted, fontSize: 14)),
          ],
        ),
      ),
    );
  }
}

class LoadingBox extends StatelessWidget {
  const LoadingBox({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

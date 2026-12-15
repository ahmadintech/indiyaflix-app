import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/movie.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';

/// Displays an interactive INDIYAFLIX share bottom sheet for a movie,
/// including quick actions, Copy Link, and a 3-dot More button that launches
/// the phone's native shareable apps sheet.
Future<void> showMovieShareSheet(BuildContext context, Movie movie) {
  final shareLink = movie.isYouTubeUrl
      ? movie.videoUrl
      : 'https://indiyaflix.app/watch/${movie.id}';
  final shareMessage =
      'Watch "${movie.title}" (${movie.fassararLabel}) on INDIYAFLIX!\n$shareLink';

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Share "${movie.title}"',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Invite friends to stream on INDIYAFLIX',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _ShareOption(
                      icon: Icons.chat_rounded,
                      label: 'WhatsApp',
                      color: const Color(0xFF25D366),
                      onTap: () => _openSystemShare(
                        ctx,
                        shareMessage,
                        shareLink,
                        subject: movie.title,
                      ),
                    ),
                    const SizedBox(width: 14),
                    _ShareOption(
                      icon: Icons.send_rounded,
                      label: 'Telegram',
                      color: const Color(0xFF229ED9),
                      onTap: () => _openSystemShare(
                        ctx,
                        shareMessage,
                        shareLink,
                        subject: movie.title,
                      ),
                    ),
                    const SizedBox(width: 14),
                    _ShareOption(
                      icon: Icons.alternate_email_rounded,
                      label: 'X / Social',
                      color: const Color(0xFF64748B),
                      onTap: () => _openSystemShare(
                        ctx,
                        shareMessage,
                        shareLink,
                        subject: movie.title,
                      ),
                    ),
                    const SizedBox(width: 14),
                    _ShareOption(
                      icon: Icons.link_rounded,
                      label: 'Copy Link',
                      color: AppColors.primaryAccent,
                      onTap: () => _copyAndClose(ctx, shareLink),
                    ),
                    const SizedBox(width: 14),
                    _ShareOption(
                      key: const Key('share_more_apps_btn'),
                      icon: Icons.more_horiz_rounded,
                      label: 'More',
                      color: theme.colorScheme.onSurface,
                      onTap: () => _openSystemShare(
                        ctx,
                        shareMessage,
                        shareLink,
                        subject: movie.title,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  border: Border.all(
                    color: theme.colorScheme.outline,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        shareLink,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => _copyAndClose(ctx, shareLink),
                      child: const Text(
                        'Copy',
                        style: TextStyle(
                          color: AppColors.primaryAccent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

Future<void> _openSystemShare(
  BuildContext context,
  String message,
  String link, {
  required String subject,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  Navigator.of(context).pop();
  try {
    await Share.share(message, subject: '$subject — INDIYAFLIX');
  } catch (_) {
    // Graceful fallback if native share sheet is unavailable (e.g. headless test)
    await Clipboard.setData(ClipboardData(text: link));
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Share link copied to clipboard'),
        duration: Duration(seconds: 2),
      ),
    );
  }
}

void _copyAndClose(BuildContext context, String link) {
  Clipboard.setData(ClipboardData(text: link));
  Navigator.of(context).pop();
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Movie link copied to clipboard'),
      duration: Duration(seconds: 2),
    ),
  );
}

class _ShareOption extends StatelessWidget {
  const _ShareOption({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(color: color.withValues(alpha: 0.35)),
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

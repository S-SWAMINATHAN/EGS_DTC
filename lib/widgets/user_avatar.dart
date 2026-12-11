import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_spacing.dart';
import '../core/app_text_styles.dart';
import '../providers/avatar_provider.dart';

/// Shows the user's photo, emoji avatar, or the first letter of the name.
/// Set [light] = true when drawing on top of a gradient.
class UserAvatar extends StatelessWidget {
  final double radius;
  final String name;
  final bool light;
  const UserAvatar({
    super.key,
    required this.radius,
    required this.name,
    this.light = false,
  });

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AvatarProvider>();
    final accent = context.accent;

    if (a.photo != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: accent.withValues(alpha: 0.2),
        backgroundImage: MemoryImage(a.photo!),
      );
    }
    if (a.emoji != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: light ? Colors.white : accent.withValues(alpha: 0.15),
        child: Text(a.emoji!, style: TextStyle(fontSize: radius)),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: light ? Colors.white : accent,
      child: Text(
        name.isEmpty ? '?' : name[0].toUpperCase(),
        style: TextStyle(
          fontSize: radius * 0.85,
          fontWeight: FontWeight.w800,
          color: light ? accent : Colors.white,
        ),
      ),
    );
  }
}

Future<void> showAvatarSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => Consumer<AvatarProvider>(
      builder: (ctx, a, child) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Choose your avatar', style: AppTextStyles.title),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  for (final e in AvatarProvider.emojis)
                    GestureDetector(
                      onTap: () => a.setEmoji(e),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 56,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: ctx.accent.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: a.emoji == e
                                ? ctx.accent
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: Text(e, style: const TextStyle(fontSize: 28)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.photo_library_rounded),
                  label: const Text('Choose from gallery'),
                  onPressed: () => _pickPhoto(ctx, a),
                ),
              ),
              if (a.photo != null || a.emoji != null)
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    icon: const Icon(Icons.restart_alt_rounded,
                        color: AppColors.expense),
                    label: const Text('Remove picture',
                        style: TextStyle(color: AppColors.expense)),
                    onPressed: () => a.reset(),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> _pickPhoto(BuildContext context, AvatarProvider a) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final x = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 400,
      maxHeight: 400,
      imageQuality: 75,
    );
    if (x == null) return;
    final bytes = await x.readAsBytes();
    if (bytes.length > 600 * 1024) {
      messenger.showSnackBar(
        const SnackBar(content: Text('That image is too large')),
      );
      return;
    }
    await a.setPhoto(bytes);
    if (context.mounted) Navigator.pop(context);
  } catch (e) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not pick the image')),
    );
  }
}
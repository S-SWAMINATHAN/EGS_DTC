import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_spacing.dart';
import '../core/app_text_styles.dart';
import '../providers/avatar_provider.dart';

/// Shows the user's photo, icon avatar, or the first letter of the name.
/// Set [light] = true when drawing on a solid primary-color surface.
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
    final accent = light && !AppColors.isDark(context)
        ? Theme.of(context).colorScheme.primary
        : context.accent;

    if (a.photo != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: accent.withValues(alpha: 0.2),
        backgroundImage: MemoryImage(a.photo!),
      );
    }
    if (a.avatar != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: light ? Colors.white : accent.withValues(alpha: 0.15),
        child: Icon(
          AvatarProvider.iconForAvatar(a.avatar),
          size: radius * 1.1,
          color: accent,
        ),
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
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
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
                  for (final avatar in AvatarProvider.avatars)
                    GestureDetector(
                      onTap: () => a.setAvatar(avatar.$1),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 56,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: ctx.accent.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: a.avatar == avatar.$1
                                ? ctx.accent
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: Icon(avatar.$2, size: 24, color: ctx.accent),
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
              if (a.photo != null || a.avatar != null)
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    icon: Icon(
                      Icons.restart_alt_rounded,
                      color: Theme.of(ctx).colorScheme.error,
                    ),
                    label: Text(
                      'Remove picture',
                      style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                    ),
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

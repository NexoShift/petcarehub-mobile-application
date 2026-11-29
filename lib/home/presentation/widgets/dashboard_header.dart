import 'package:material_ui/material_ui.dart';

import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/profile_avatar.dart';

/// Encabezado del dashboard: avatar, rol y saludo ("Dueño de mascota / ¡Hola, Roberto!").
/// Tocar el avatar abre "Mi perfil".
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    super.key,
    required this.role,
    required this.greeting,
    this.imageUrl,
    this.initials,
    this.dark = false,
    this.onAvatarTap,
    this.trailing = const [],
  });

  final String role;
  final String greeting;
  final String? imageUrl;
  final String? initials;
  final bool dark;
  final VoidCallback? onAvatarTap;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Semantics(
          button: onAvatarTap != null,
          label: onAvatarTap == null ? null : 'Mi perfil',
          child: InkResponse(
            key: onAvatarTap == null ? null : const Key('profile.open'),
            onTap: onAvatarTap,
            radius: 28,
            child: ProfileAvatar(radius: 22, imageUrl: imageUrl, initials: initials),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                role,
                style: text.labelSmall?.copyWith(
                  color: dark ? Colors.white70 : AppColors.textMuted,
                ),
              ),
              Text(
                greeting,
                overflow: TextOverflow.ellipsis,
                style: text.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: dark ? Colors.white : AppColors.navy,
                ),
              ),
            ],
          ),
        ),
        ...trailing,
      ],
    );
  }
}

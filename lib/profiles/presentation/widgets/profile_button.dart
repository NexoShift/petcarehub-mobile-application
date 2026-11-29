import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../shared/presentation/widgets/profile_avatar.dart';
import '../../application/profiles_store.dart';

/// Avatar del usuario que abre "Mi perfil". Va arriba a la derecha de cada
/// pestaña: el perfil ya no ocupa un lugar en la barra inferior.
class ProfileButton extends StatelessWidget {
  const ProfileButton({super.key, required this.onPressed, this.radius = 18});

  final VoidCallback onPressed;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final profiles = context.watch<ProfilesStore>();
    final owner = profiles.petOwner;
    final vet = profiles.veterinarian;
    final clinic = profiles.clinic;

    final String? imageUrl;
    final String? initials;
    if (owner != null) {
      imageUrl = owner.profileImageUrl;
      initials = ProfileAvatar.initialsOf(owner.firstName, owner.lastName);
    } else if (vet != null) {
      imageUrl = vet.profileImageUrl;
      initials = ProfileAvatar.initialsOf(vet.firstName, vet.lastName);
    } else {
      imageUrl = clinic?.profileImageUrl;
      final words = (clinic?.name ?? '').trim().split(RegExp(r'\s+'));
      initials = clinic == null
          ? null
          : ProfileAvatar.initialsOf(words.first, words.length > 1 ? words[1] : '');
    }

    return Semantics(
      button: true,
      label: 'Mi perfil',
      child: Tooltip(
        message: 'Mi perfil',
        child: InkResponse(
          key: const Key('profile.open'),
          radius: radius + 6,
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: ProfileAvatar(radius: radius, imageUrl: imageUrl, initials: initials),
          ),
        ),
      ),
    );
  }
}

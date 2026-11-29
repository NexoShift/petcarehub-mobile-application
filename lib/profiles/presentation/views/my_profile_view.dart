import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/app_routes.dart';
import '../../../../iam/application/iam_store.dart';
import '../../../../shared/presentation/theme/app_colors.dart';
import '../../../../shared/presentation/widgets/app_card.dart';
import '../../../../shared/presentation/widgets/profile_avatar.dart';
import '../../../../shared/presentation/widgets/section_header.dart';
import '../../../../shared/presentation/widgets/status_chip.dart';
import '../../application/pets_store.dart';
import '../../application/profiles_store.dart';
import '../../domain/model/pet_owner.dart';

/// "Mi perfil": los datos del usuario ordenados y de solo lectura. El dueño los cambia con
/// "Editar perfil" (otra pantalla); el veterinario y la clínica los editan desde la web.
class MyProfileView extends StatelessWidget {
  const MyProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final profiles = context.watch<ProfilesStore>();
    final owner = profiles.petOwner;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Mi perfil', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (owner != null) _OwnerProfile(owner: owner) else const _ClinicProfile(),
          const SizedBox(height: 24),
          const _AccountSection(),
        ],
      ),
    );
  }
}

/// Cabecera común: foto, nombre, correo y el rol.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.name,
    required this.email,
    required this.role,
    this.imageUrl,
    this.initials,
    this.fallbackIcon = Icons.person,
    this.extra,
  });

  final String name;
  final String email;
  final String role;
  final String? imageUrl;
  final String? initials;
  final IconData fallbackIcon;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      key: const Key('profile.header'),
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
      child: Column(
        children: [
          ProfileAvatar(radius: 48, imageUrl: imageUrl, initials: initials, fallbackIcon: fallbackIcon),
          const SizedBox(height: 12),
          Text(
            name,
            textAlign: TextAlign.center,
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: AppColors.navy),
          ),
          const SizedBox(height: 2),
          Text(
            email,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 10),
          StatusChip(label: role, color: AppColors.turquoise),
          if (extra != null) ...[const SizedBox(height: 16), extra!],
        ],
      ),
    );
  }
}

/// Un dato con su ícono, su nombre y su valor ("Sin registrar" si falta).
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value, this.valueKey});

  final IconData icon;
  final String label;
  final String? value;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final missing = value == null || value!.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.turquoiseSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.deepBlue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: text.labelSmall?.copyWith(color: AppColors.textMuted)),
                const SizedBox(height: 2),
                Text(
                  missing ? 'Sin registrar' : value!,
                  key: valueKey,
                  style: text.bodyLarge?.copyWith(
                    fontWeight: missing ? FontWeight.w400 : FontWeight.w600,
                    color: missing ? AppColors.textMuted : AppColors.text,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta con varios [_InfoRow] separados por líneas.
class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.rows, this.footer});

  final List<Widget> rows;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0) const Divider(height: 1, indent: 64, color: AppColors.border),
            row,
          ],
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Text(
                footer!,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textMuted, fontStyle: FontStyle.italic),
              ),
            ),
        ],
      ),
    );
  }
}

/// +51 987 689 268
String? _formatPhone(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  final digits = value.replaceAll(RegExp(r'\D'), '');
  final local = digits.startsWith('51') && digits.length == 11 ? digits.substring(2) : digits;
  if (local.length != 9) return value;
  return '+51 ${local.substring(0, 3)} ${local.substring(3, 6)} ${local.substring(6)}';
}

class _OwnerProfile extends StatelessWidget {
  const _OwnerProfile({required this.owner});

  final PetOwner owner;

  @override
  Widget build(BuildContext context) {
    final pets = context.watch<PetsStore>().activePets.length;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ProfileHeader(
          name: owner.fullName,
          email: owner.email,
          role: 'Dueño de mascota',
          imageUrl: owner.profileImageUrl,
          initials: ProfileAvatar.initialsOf(owner.firstName, owner.lastName),
          extra: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.pets, size: 16, color: AppColors.turquoise),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  pets == 1 ? '1 mascota registrada' : '$pets mascotas registradas',
                  key: const Key('profile.petsCount'),
                  style: text.bodyMedium?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('profile.edit'),
          onPressed: () => context.push(AppRoutes.editProfile),
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text('Editar perfil'),
        ),
        const SizedBox(height: 24),
        const SectionHeader(title: 'Datos personales'),
        const SizedBox(height: 8),
        _InfoCard(
          rows: [
            _InfoRow(
              icon: Icons.badge_outlined,
              label: 'Nombres',
              value: owner.firstName,
              valueKey: const Key('profile.firstName'),
            ),
            _InfoRow(
              icon: Icons.badge_outlined,
              label: 'Apellidos',
              value: owner.lastName,
              valueKey: const Key('profile.lastName'),
            ),
            _InfoRow(icon: Icons.mail_outline, label: 'Correo', value: owner.email),
            _InfoRow(
              icon: Icons.phone_outlined,
              label: 'Teléfono móvil',
              value: _formatPhone(owner.phoneNumber),
              valueKey: const Key('profile.phone'),
            ),
            _InfoRow(icon: Icons.wc_outlined, label: 'Sexo', value: owner.sex?.label),
          ],
        ),
      ],
    );
  }
}

/// Ficha del veterinario y de su clínica (solo lectura en el móvil).
class _ClinicProfile extends StatelessWidget {
  const _ClinicProfile();

  @override
  Widget build(BuildContext context) {
    final profiles = context.watch<ProfilesStore>();
    final session = context.watch<IamStore>().session;
    final vet = profiles.veterinarian;
    final clinic = profiles.clinic;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ProfileHeader(
          name: vet != null ? 'Dr(a). ${vet.fullName}' : clinic?.name ?? '',
          email: session?.email ?? '',
          role: vet != null
              ? 'Médico veterinario'
              : (session?.isClinicAdmin ?? false)
              ? 'Administrador de la clínica'
              : 'Clínica',
          imageUrl: vet?.profileImageUrl ?? clinic?.profileImageUrl,
          initials: vet == null ? null : ProfileAvatar.initialsOf(vet.firstName, vet.lastName),
          fallbackIcon: Icons.local_hospital,
        ),
        if (vet != null) ...[
          const SizedBox(height: 24),
          const SectionHeader(title: 'Datos profesionales'),
          const SizedBox(height: 8),
          _InfoCard(
            rows: [
              _InfoRow(
                icon: Icons.verified_outlined,
                label: 'Colegiatura CMVP',
                value: vet.licenseNumber,
                valueKey: const Key('profile.license'),
              ),
              _InfoRow(icon: Icons.medical_services_outlined, label: 'Especialidad', value: vet.specialty),
              _InfoRow(icon: Icons.phone_outlined, label: 'Teléfono', value: _formatPhone(vet.phoneNumber)),
            ],
          ),
        ],
        const SizedBox(height: 24),
        const SectionHeader(title: 'Centro veterinario'),
        const SizedBox(height: 8),
        if (clinic == null)
          AppCard(
            child: Text(
              'Tu perfil de veterinario aún no está registrado. Pide al administrador de tu clínica que lo complete desde la web.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          )
        else
          _InfoCard(
            rows: [
              _InfoRow(
                icon: Icons.local_hospital_outlined,
                label: 'Clínica',
                value: clinic.name,
                valueKey: const Key('profile.clinic'),
              ),
              _InfoRow(icon: Icons.place_outlined, label: 'Dirección', value: clinic.address),
              _InfoRow(
                icon: Icons.phone_outlined,
                label: 'Teléfono',
                value: _formatPhone(clinic.phoneNumber),
              ),
              _InfoRow(icon: Icons.receipt_long_outlined, label: 'RUC', value: clinic.ruc),
            ],
            footer: 'Los datos de la clínica y del equipo se editan desde la web.',
          ),
      ],
    );
  }
}

class _AccountSection extends StatelessWidget {
  const _AccountSection();

  @override
  Widget build(BuildContext context) {
    // El vet agregado por la clínica no paga: el plan lo gestiona el titular.
    final managesPlan = !(context.watch<IamStore>().session?.isClinicMember ?? true);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Cuenta'),
        const SizedBox(height: 8),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              if (managesPlan) ...[
                ListTile(
                  key: const Key('profile.plan'),
                  leading: const Icon(Icons.workspace_premium_outlined, color: AppColors.navy),
                  title: const Text('Mi plan'),
                  subtitle: const Text('Planes, pago y renovación'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.plans),
                ),
                const Divider(height: 1, color: AppColors.border),
              ],
              ListTile(
                leading: const Icon(Icons.lock_outline, color: AppColors.navy),
                title: const Text('Cambiar contraseña'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppRoutes.changePassword),
              ),
              const Divider(height: 1, color: AppColors.border),
              ListTile(
                leading: const Icon(Icons.logout, color: AppColors.danger),
                title: const Text('Cerrar sesión', style: TextStyle(color: AppColors.danger)),
                onTap: () => context.read<IamStore>().signOut(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

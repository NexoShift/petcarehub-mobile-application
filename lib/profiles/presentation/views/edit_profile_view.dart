import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../shared/domain/api_error.dart';
import '../../../../shared/domain/picked_image.dart';
import '../../../../shared/presentation/theme/app_colors.dart';
import '../../../../shared/presentation/validators.dart';
import '../../../../shared/presentation/widgets/app_card.dart';
import '../../../../shared/presentation/widgets/error_banner.dart';
import '../../../../shared/presentation/widgets/labeled_field.dart';
import '../../../../shared/presentation/widgets/photo_picker_field.dart';
import '../../../../shared/presentation/widgets/primary_button.dart';
import '../../../../shared/presentation/widgets/profile_avatar.dart';
import '../../../../shared/presentation/widgets/section_header.dart';
import '../../application/profiles_store.dart';
import '../../domain/model/person_sex.dart';
import '../../domain/model/pet_owner.dart';

/// Editar los datos y la foto del dueño. Al guardar vuelve a "Mi perfil".
class EditProfileView extends StatefulWidget {
  const EditProfileView({super.key, required this.owner});

  final PetOwner owner;

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  final _formKey = GlobalKey<FormState>();
  late final _firstName = TextEditingController(text: widget.owner.firstName);
  late final _lastName = TextEditingController(text: widget.owner.lastName);
  late final _phone = TextEditingController(text: FormValidators.fromApiPhone(widget.owner.phoneNumber));
  late PersonSex? _sex = widget.owner.sex;
  PickedImage? _preview;
  bool _saving = false;
  bool _uploading = false;
  String? _error;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _uploadPhoto(PickedImage image) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _preview = image;
      _uploading = true;
    });
    try {
      await context.read<ProfilesStore>().updatePetOwnerImage(image);
      messenger.showSnackBar(const SnackBar(content: Text('Foto actualizada')));
    } on ApiError catch (error) {
      setState(() => _preview = null);
      messenger.showSnackBar(SnackBar(content: Text('No se pudo subir la foto: ${error.message}')));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<ProfilesStore>().updatePetOwner(
        firstName: _firstName.text,
        lastName: _lastName.text,
        phoneNumber: FormValidators.toApiPhone(_phone.text),
        sex: _sex,
      );
      messenger.showSnackBar(const SnackBar(content: Text('Datos guardados')));
      // El router se refresca cuando cambia el perfil: se vuelve después de ese refresco.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.pop();
      });
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = 'No se pudieron guardar los cambios: ${error.message}');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final owner = context.watch<ProfilesStore>().petOwner ?? widget.owner;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Editar perfil', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                PhotoPickerField(
                  imageUrl: owner.profileImageUrl,
                  preview: _preview,
                  initials: ProfileAvatar.initialsOf(owner.firstName, owner.lastName),
                  fallbackIcon: Icons.person,
                  onPicked: _uploadPhoto,
                ),
                if (_uploading) const CircularProgressIndicator(),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              owner.fullName,
              textAlign: TextAlign.center,
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
            ),
            Text(
              owner.email,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 4),
            Text(
              'Toca la foto para cambiarla',
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Datos personales'),
            const SizedBox(height: 8),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LabeledField(
                    label: 'Nombres',
                    child: TextFormField(
                      key: const Key('profile.firstName'),
                      controller: _firstName,
                      textCapitalization: TextCapitalization.words,
                      validator: (v) => FormValidators.required(v, 'Ingresa tus nombres'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  LabeledField(
                    label: 'Apellidos',
                    child: TextFormField(
                      key: const Key('profile.lastName'),
                      controller: _lastName,
                      textCapitalization: TextCapitalization.words,
                      validator: (v) => FormValidators.required(v, 'Ingresa tus apellidos'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  LabeledField(
                    label: 'Teléfono móvil',
                    hint: 'Opcional',
                    child: TextFormField(
                      key: const Key('profile.phone'),
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      validator: FormValidators.optionalPeruvianMobile,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(9),
                      ],
                      decoration: const InputDecoration(prefixText: '+51 '),
                    ),
                  ),
                  const SizedBox(height: 16),
                  LabeledField(
                    label: 'Sexo',
                    hint: 'Opcional',
                    child: SegmentedButton<PersonSex>(
                      emptySelectionAllowed: true,
                      showSelectedIcon: false,
                      segments: [
                        for (final s in PersonSex.values) ButtonSegment(value: s, label: Text(s.label)),
                      ],
                      selected: {?_sex},
                      onSelectionChanged: (s) => setState(() => _sex = s.isEmpty ? null : s.first),
                      style: SegmentedButton.styleFrom(
                        selectedBackgroundColor: AppColors.turquoiseSoft,
                        selectedForegroundColor: AppColors.navy,
                      ),
                    ),
                  ),
                  if (_error != null) ...[const SizedBox(height: 16), ErrorBanner(_error!)],
                  const SizedBox(height: 16),
                  PrimaryButton(
                    key: const Key('profile.save'),
                    label: 'Guardar cambios',
                    showArrow: false,
                    loading: _saving,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

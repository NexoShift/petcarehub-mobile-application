import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../ai_assistance/presentation/views/owner_assistant_view.dart';
import '../../../app/app_routes.dart';
import '../../../profiles/application/pets_store.dart';
import '../../../profiles/application/profiles_store.dart';
import '../../../profiles/presentation/widgets/pet_photo.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/empty_state.dart';

/// Pestaña "Asistente IA" del dueño: elige la mascota arriba y conversa sobre ella.
/// El asistente solo responde sobre la mascota elegida.
class AssistantTabView extends StatefulWidget {
  const AssistantTabView({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  State<AssistantTabView> createState() => _AssistantTabViewState();
}

class _AssistantTabViewState extends State<AssistantTabView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load({bool force = false}) async {
    final ownerId = context.read<ProfilesStore>().petOwner?.id;
    if (ownerId != null) await context.read<PetsStore>().load(ownerId, force: force);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PetsStore>();
    final pets = store.activePets;
    // selectedPet ya es una mascota activa (o la primera).
    final selected = store.selectedPet;
    final petId = selected?.id;

    Widget body;
    if (store.status == LoadStatus.error) {
      body = EmptyState(
        icon: Icons.wifi_off,
        title: 'No se pudieron cargar tus mascotas',
        message: store.error,
        actionLabel: 'Reintentar',
        onAction: () => _load(force: true),
      );
    } else if (store.status != LoadStatus.loaded) {
      body = const Center(child: CircularProgressIndicator());
    } else if (petId == null) {
      body = EmptyState(
        icon: Icons.pets,
        title: 'Registra a tu mascota',
        message: 'El asistente responde sobre la salud de tus mascotas registradas.',
        actionLabel: 'Registrar mascota',
        onAction: () => context.push(AppRoutes.newPet),
      );
    } else {
      body = Column(
        children: [
          if (pets.length > 1)
            SizedBox(
              height: 56,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                scrollDirection: Axis.horizontal,
                itemCount: pets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final pet = pets[i];
                  final isSelected = pet.id == petId;
                  return ChoiceChip(
                    key: Key('assistant.pet.${pet.id}'),
                    avatar: ClipOval(child: PetPhoto(pet: pet, size: 24, radius: 12)),
                    label: Text(pet.name),
                    selected: isSelected,
                    showCheckmark: false,
                    selectedColor: AppColors.navy,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppColors.text,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => context.read<PetsStore>().select(pet.id),
                  );
                },
              ),
            ),
          // La clave hace que al cambiar de mascota se abra su propia conversación.
          Expanded(child: OwnerAssistantView(key: ValueKey(petId), petId: petId, embedded: true)),
        ],
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          selected == null || pets.length < 2 ? 'Asistente IA' : 'Asistente IA · ${selected.name}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [...widget.actions, const SizedBox(width: 8)],
      ),
      body: body,
    );
  }
}

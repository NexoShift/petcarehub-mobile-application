import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/app_routes.dart';
import '../../../../shared/presentation/theme/app_colors.dart';
import '../../../../shared/presentation/widgets/empty_state.dart';
import '../../../application/pets_store.dart';
import '../../../application/profiles_store.dart';
import '../../widgets/pet_list_tile.dart';

/// Pestaña "Mis mascotas" del dueño.
class PetListView extends StatefulWidget {
  const PetListView({super.key, this.actions = const []});

  /// Arriba a la derecha (el avatar que abre el perfil cuando es una pestaña).
  final List<Widget> actions;

  @override
  State<PetListView> createState() => _PetListViewState();
}

class _PetListViewState extends State<PetListView> {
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
    final archived = store.archivedPets;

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
    } else if (pets.isEmpty && archived.isEmpty) {
      body = EmptyState(
        icon: Icons.pets,
        title: 'Aún no registras mascotas',
        message: 'Registra a tu mascota para tener su historia clínica en un solo lugar.',
        actionLabel: 'Registrar mascota',
        onAction: () => context.push(AppRoutes.newPet),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: () => _load(force: true),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            for (final pet in pets) ...[
              PetListTile(pet: pet, onTap: () => context.push(AppRoutes.pet(pet.id))),
              const SizedBox(height: 12),
            ],
            if (archived.isNotEmpty)
              // Archivadas: se conservan con su historia, pero no cuentan para el plan.
              ExpansionTile(
                key: const Key('pets.archived'),
                tilePadding: EdgeInsets.zero,
                title: Text('Archivadas (${archived.length})'),
                subtitle: const Text('No cuentan para tu plan. Puedes restaurarlas.'),
                children: [
                  for (final pet in archived) ...[
                    Opacity(
                      opacity: 0.7,
                      child: PetListTile(pet: pet, onTap: () => context.push(AppRoutes.pet(pet.id))),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Mis mascotas', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [...widget.actions, const SizedBox(width: 8)],
      ),
      body: body,
      floatingActionButton: pets.isEmpty && archived.isEmpty
          ? null
          : FloatingActionButton.extended(
              backgroundColor: AppColors.turquoise,
              foregroundColor: AppColors.navy,
              onPressed: () => context.push(AppRoutes.newPet),
              icon: const Icon(Icons.add),
              label: const Text('Nueva mascota'),
            ),
    );
  }
}

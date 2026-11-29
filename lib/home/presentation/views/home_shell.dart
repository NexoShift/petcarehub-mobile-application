import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../iam/application/iam_store.dart';
import '../../../iam/domain/model/user_session.dart';
import '../../../shared/presentation/theme/app_colors.dart';

/// Una pestaña de la barra inferior: la rama de go_router que abre y cómo se ve.
class HomeTab {
  const HomeTab(this.branch, this.label, this.icon, this.selectedIcon);

  final int branch;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Barra inferior según el rol. El perfil ya no es una pestaña: se abre desde
/// el avatar de arriba a la derecha.
///
/// - Dueño: Inicio, Mis mascotas, Asistente IA y Mi plan.
/// - Veterinario: Inicio, Pacientes, Consultas y Análisis IA (y Mi plan si
///   además administra la clínica).
/// - Administrador de la clínica: Pacientes y Mi plan.
///
/// Cada pestaña es una rama de StatefulShellRoute, así que conserva su scroll y
/// su estado al cambiar de pestaña.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  /// Índices de rama de go_router (el orden de las ramas en app_router.dart).
  static const homeBranch = 0;
  static const petsBranch = 1;
  static const consultationsBranch = 2;
  static const assistantBranch = 3;
  static const myPlanBranch = 4;
  static const patientsBranch = 5;
  static const visionBranch = 6;

  static const _home = HomeTab(homeBranch, 'Inicio', Icons.home_outlined, Icons.home);
  static const _plan = HomeTab(
    myPlanBranch,
    'Mi plan',
    Icons.workspace_premium_outlined,
    Icons.workspace_premium,
  );

  static List<HomeTab> tabsFor(UserSession? session) {
    if (session?.isPetOwner ?? false) {
      return const [
        _home,
        HomeTab(petsBranch, 'Mis mascotas', Icons.pets_outlined, Icons.pets),
        HomeTab(assistantBranch, 'Asistente IA', Icons.smart_toy_outlined, Icons.smart_toy),
        _plan,
      ];
    }
    if (session?.isVeterinarian ?? false) {
      return [
        _home,
        const HomeTab(patientsBranch, 'Pacientes', Icons.groups_outlined, Icons.groups),
        const HomeTab(
          consultationsBranch,
          'Consultas',
          Icons.medical_services_outlined,
          Icons.medical_services,
        ),
        const HomeTab(
          visionBranch,
          'Análisis IA',
          Icons.center_focus_strong_outlined,
          Icons.center_focus_strong,
        ),
        if (session!.isClinicAdmin) _plan,
      ];
    }
    // Administrador de la clínica: su inicio es el directorio de pacientes.
    return const [HomeTab(homeBranch, 'Pacientes', Icons.groups_outlined, Icons.groups), _plan];
  }

  @override
  Widget build(BuildContext context) {
    final tabs = tabsFor(context.watch<IamStore>().session);
    final current = tabs.indexWhere((t) => t.branch == navigationShell.currentIndex);

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: AppColors.turquoiseSoft,
        selectedIndex: current < 0 ? 0 : current,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          for (final tab in tabs)
            NavigationDestination(
              key: Key('tab.${tab.branch}'),
              icon: Icon(tab.icon),
              selectedIcon: Icon(tab.selectedIcon, color: AppColors.navy),
              label: tab.label,
            ),
        ],
        onDestinationSelected: (index) {
          final branch = tabs[index].branch;
          // Tocar la pestaña activa vuelve a su pantalla inicial.
          navigationShell.goBranch(branch, initialLocation: branch == navigationShell.currentIndex);
        },
      ),
    );
  }
}

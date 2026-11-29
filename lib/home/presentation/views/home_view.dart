import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../iam/application/iam_store.dart';
import '../../../profiles/presentation/widgets/profile_button.dart';
import 'owner_dashboard_view.dart';
import 'patients_directory_view.dart';
import 'vet_home_view.dart';

/// Pestaña "Inicio": el contenido depende del rol. El administrador de la
/// clínica no atiende consultas, así que su inicio es el directorio de pacientes.
class HomeView extends StatelessWidget {
  const HomeView({super.key, required this.onOpenProfile});

  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<IamStore>().session;
    if (session?.isPetOwner ?? false) return OwnerDashboardView(onOpenProfile: onOpenProfile);
    if (session?.isVeterinarian ?? false) return VetHomeView(onOpenProfile: onOpenProfile);
    return PatientsDirectoryView(actions: [ProfileButton(onPressed: onOpenProfile)]);
  }
}

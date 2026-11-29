import 'package:material_ui/material_ui.dart';

import '../../../shared/domain/api_error.dart';
import '../../../shared/presentation/theme/app_colors.dart';
import '../../../shared/presentation/widgets/error_banner.dart';
import '../../../shared/presentation/widgets/primary_button.dart';
import '../../domain/model/commands/medical_history_validation.dart';
import '../medical_history_error_messages.dart';

/// Hoja inferior de los formularios de la historia. Solo se cierra si la API
/// aceptó el registro, para no perder lo escrito.
class HistoryFormSheet extends StatefulWidget {
  const HistoryFormSheet({
    super.key,
    required this.title,
    required this.submitLabel,
    required this.onSubmit,
    required this.child,
  });

  final String title;
  final String submitLabel;

  /// Arma el command (puede lanzar [MedicalHistoryValidationException]) y lo envía.
  final Future<void> Function() onSubmit;
  final Widget child;

  @override
  State<HistoryFormSheet> createState() => _HistoryFormSheetState();
}

class _HistoryFormSheetState extends State<HistoryFormSheet> {
  bool _saving = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSubmit();
      if (mounted) Navigator.of(context).pop();
    } on MedicalHistoryValidationException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = medicalHistoryErrorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return PopScope(
      canPop: !_saving,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.title,
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
            ),
            const SizedBox(height: 16),
            widget.child,
            if (_error != null) ...[const SizedBox(height: 12), ErrorBanner(_error!)],
            const SizedBox(height: 16),
            PrimaryButton(
              key: const Key('historySheet.submit'),
              label: widget.submitLabel,
              showArrow: false,
              loading: _saving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showHistoryFormSheet(BuildContext context, {required WidgetBuilder builder}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      builder: builder,
    );

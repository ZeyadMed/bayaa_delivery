import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routes/routes.dart';
import '../../../../core/service_locator/service_locator.dart';
import '../../../../extensions/context_extension.dart';
import '../../../shared/data/driver_api.dart';
import '../../../shared/models/driver_model.dart';
import '../../../shared/widgets/driver_colors.dart';
import '../../data/freelance_api.dart';
import '../../models/freelance_document.dart';
import '../../models/register_args.dart';
import '../../services/freelance_session.dart';
import '../logic/freelance_form_cubit.dart';
import 'widget/document_tile.dart';

/// Freelance sign-up ([register] given) or editing a Pending / Rejected
/// account's data and photos. Three steps: personal data, vehicle, the 7
/// document photos.
class FreelanceFormScreen extends StatelessWidget {
  const FreelanceFormScreen({super.key, this.register});

  final RegisterArgs? register;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => FreelanceFormCubit(
        getIt<FreelanceApi>(),
        getIt<DriverApi>(),
        register: register,
        initial: register == null ? FreelanceSession.driver.value : null,
      ),
      child: const _FormView(),
    );
  }
}

class _FormView extends StatefulWidget {
  const _FormView();

  @override
  State<_FormView> createState() => _FormViewState();
}

class _FormViewState extends State<_FormView> {
  final _personalKey = GlobalKey<FormState>();
  final _vehicleKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _nationalId;
  late final TextEditingController _plate;
  String? _vehicleType;

  FreelanceFormCubit get _cubit => context.read<FreelanceFormCubit>();

  @override
  void initState() {
    super.initState();
    final d = context.read<FreelanceFormCubit>().initial;
    _name = TextEditingController(text: d?.fullName ?? '');
    _nationalId = TextEditingController(text: d?.nationalId ?? '');
    _plate = TextEditingController(text: d?.vehiclePlate ?? '');
    _vehicleType = d?.vehicleType;
  }

  @override
  void dispose() {
    _name.dispose();
    _nationalId.dispose();
    _plate.dispose();
    super.dispose();
  }

  FreelanceFields _fields() => FreelanceFields(
    fullName: _name.text.trim(),
    nationalId: FreelanceFormCubit.normalizeNationalId(_nationalId.text),
    vehicleType: _vehicleType,
    vehiclePlate: _plate.text.trim(),
  );

  GlobalKey<FormState>? _keyOf(int step) => switch (step) {
    0 => _personalKey,
    1 => _vehicleKey,
    _ => null,
  };

  bool _validateStep(int step) =>
      _keyOf(step)?.currentState?.validate() ?? true;

  void _next() {
    FocusScope.of(context).unfocus();
    final step = _cubit.state.step;
    if (_validateStep(step)) _cubit.goToStep(step + 1);
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    // Every step is built (IndexedStack), so each form can be checked.
    for (final step in [0, 1]) {
      if (!_validateStep(step)) {
        _cubit.goToStep(step);
        // Show the errors on the now visible step.
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _validateStep(step),
        );
        return;
      }
    }
    _cubit.submit(_fields());
  }

  Future<void> _pick(FreelanceDocument doc) async {
    final file = await pickDocumentPhoto(context, doc.label);
    if (file != null && mounted) _cubit.setPhoto(doc, file);
  }

  Future<void> _askCode() async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => _NewCodeDialog(phone: _cubit.phoneNumber ?? ''),
    );
    if (code != null && mounted) {
      _cubit.setCode(code);
      context.showSuccessMessage('تمام، دوس "إرسال" تاني');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;
    return MultiBlocListener(
      listeners: [
        BlocListener<FreelanceFormCubit, FreelanceFormState>(
          listenWhen: (p, c) => p.doneTick != c.doneTick,
          listener: (context, state) {
            context.showSuccessMessage(state.doneMessage ?? 'تمام');
            context.go(Routes.freelanceStatus);
          },
        ),
        BlocListener<FreelanceFormCubit, FreelanceFormState>(
          listenWhen: (p, c) => p.codeSentTick != c.codeSentTick,
          listener: (_, _) => _askCode(),
        ),
      ],
      child: BlocBuilder<FreelanceFormCubit, FreelanceFormState>(
        builder: (context, state) {
          return PopScope(
            // Don't lose the picked photos by accident while uploading.
            canPop: !state.isSubmitting,
            child: Scaffold(
              backgroundColor: DriverColors.background,
              appBar: AppBar(
                backgroundColor: Colors.white,
                surfaceTintColor: Colors.white,
                title: Text(
                  cubit.isRegister ? 'حساب دليفري حر جديد' : 'تعديل بياناتي',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              body: Column(
                children: [
                  _StepHeader(
                    step: state.step,
                    onTap: (i) {
                      // Forward only through "التالي" when registering.
                      if (!cubit.isRegister || i <= state.step) {
                        cubit.goToStep(i);
                      }
                    },
                  ),
                  Expanded(
                    child: IndexedStack(
                      index: state.step,
                      children: [
                        _scroll(_personalStep(cubit.initial)),
                        _scroll(_vehicleStep()),
                        _scroll(_documentsStep(cubit, state)),
                      ],
                    ),
                  ),
                ],
              ),
              bottomNavigationBar: _BottomBar(
                state: state,
                isRegister: cubit.isRegister,
                canSubmit: !cubit.isRegister || cubit.hasAllPhotos,
                onBack: () => cubit.goToStep(state.step - 1),
                onNext: _next,
                onSubmit: _submit,
                onResendCode: cubit.isRegister ? cubit.resendCode : null,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _scroll(Widget child) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    child: child,
  );

  Widget _personalStep(DriverModel? initial) {
    return Form(
      key: _personalKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (initial?.status == FreelanceStatus.rejected &&
              initial?.statusReason != null) ...[
            _ReasonBanner(reason: initial!.statusReason!),
            const SizedBox(height: 14),
          ],
          _label('الاسم بالكامل (زي البطاقة)'),
          TextFormField(
            controller: _name,
            textInputAction: TextInputAction.next,
            maxLength: 200,
            validator: FreelanceFormCubit.validateName,
            decoration: _decoration(
              hint: 'مثال: أحمد محمد علي',
              icon: Icons.person_outline,
            ),
          ),
          const SizedBox(height: 6),
          _label('الرقم القومي'),
          Directionality(
            textDirection: TextDirection.ltr,
            child: TextFormField(
              controller: _nationalId,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              maxLength: 14,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩۰-۹]')),
              ],
              validator: FreelanceFormCubit.validateNationalId,
              onFieldSubmitted: (_) => _next(),
              style: const TextStyle(letterSpacing: 1.5),
              decoration: _decoration(
                hint: '14 رقم',
                icon: Icons.badge_outlined,
              ),
            ),
          ),
          if (_cubit.phoneNumber != null) ...[
            const SizedBox(height: 6),
            _label('رقم الموبايل'),
            Directionality(
              textDirection: TextDirection.ltr,
              child: TextFormField(
                initialValue: _cubit.phoneNumber,
                enabled: false,
                decoration: _decoration(icon: Icons.phone_iphone),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _vehicleStep() {
    final types = [
      ...freelanceVehicleTypes,
      // Keep a value the server has that the list doesn't.
      if (_vehicleType != null && !freelanceVehicleTypes.contains(_vehicleType))
        _vehicleType!,
    ];
    return Form(
      key: _vehicleKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _label('نوع المركبة'),
          DropdownButtonFormField<String>(
            initialValue: _vehicleType,
            items: [
              for (final t in types) DropdownMenuItem(value: t, child: Text(t)),
            ],
            onChanged: (v) => setState(() => _vehicleType = v),
            validator: FreelanceFormCubit.validateVehicleType,
            decoration: _decoration(hint: 'اختار', icon: Icons.two_wheeler),
          ),
          const SizedBox(height: 14),
          _label('رقم اللوحة'),
          TextFormField(
            controller: _plate,
            maxLength: 50,
            textInputAction: TextInputAction.done,
            validator: FreelanceFormCubit.validatePlate,
            onFieldSubmitted: (_) => _next(),
            decoration: _decoration(
              hint: 'مثال: س ط ر 1234',
              icon: Icons.pin_outlined,
            ),
          ),
        ],
      ),
    );
  }

  Widget _documentsStep(FreelanceFormCubit cubit, FreelanceFormState state) {
    final picked = cubit.isRegister
        ? state.photos.length
        : FreelanceDocument.values
              .where(
                (d) =>
                    state.photos.containsKey(d) ||
                    d.urlOf(cubit.initial) != null,
              )
              .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          cubit.isRegister
              ? 'صوّر الورق بوضوح وفي نور كويس ($picked من 7)'
              : 'غيّر بس الصور اللي محتاجة تتعدّل',
          style: const TextStyle(color: DriverColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.05,
          children: [
            for (final doc in FreelanceDocument.values)
              DocumentTile(
                label: doc.label,
                file: state.photos[doc],
                url: doc.urlOf(cubit.initial),
                enabled: !state.isSubmitting,
                onTap: () => _pick(doc),
              ),
          ],
        ),
      ],
    );
  }

  static Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6, top: 4),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
  );

  static InputDecoration _decoration({String? hint, required IconData icon}) =>
      InputDecoration(
        hintText: hint,
        counterText: '',
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: DriverColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: DriverColors.border),
        ),
      );
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.step, required this.onTap});

  final int step;
  final ValueChanged<int> onTap;

  static const List<String> _labels = ['بياناتك', 'المركبة', 'الصور'];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      child: Row(
        children: [
          for (var i = 0; i < _labels.length; i++) ...[
            if (i > 0)
              Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.only(bottom: 18),
                  color: i <= step
                      ? DriverColors.available
                      : DriverColors.border,
                ),
              ),
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => onTap(i),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 15,
                    backgroundColor: i < step
                        ? DriverColors.available
                        : i == step
                        ? DriverColors.primary
                        : DriverColors.border,
                    child: i < step
                        ? const Icon(Icons.check, size: 16, color: Colors.white)
                        : Text(
                            '${i + 1}',
                            style: TextStyle(
                              color: i == step
                                  ? Colors.white
                                  : DriverColors.muted,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _labels[i],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: i == step ? FontWeight.w800 : FontWeight.w500,
                      color: i == step ? Colors.black : DriverColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.state,
    required this.isRegister,
    required this.canSubmit,
    required this.onBack,
    required this.onNext,
    required this.onSubmit,
    this.onResendCode,
  });

  final FreelanceFormState state;
  final bool isRegister;
  final bool canSubmit;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onSubmit;
  final VoidCallback? onResendCode;

  @override
  Widget build(BuildContext context) {
    final isLast = state.step == FreelanceFormCubit.stepsCount - 1;
    final progress = state.progress;
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        10 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            blurRadius: 12,
            color: Colors.black12,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                state.errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: DriverColors.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (isLast && state.submitFailed && onResendCode != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: state.isResendingCode
                  ? const Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : TextButton(
                      onPressed: onResendCode,
                      child: const Text('الكود انتهى أو غلط؟ ابعت كود جديد'),
                    ),
            ),
          if (state.isSubmitting && progress != null) ...[
            LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 4),
            Text(
              'بنرفع الصور... ${(progress * 100).round()}%',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: DriverColors.muted),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              if (state.step > 0) ...[
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: state.isSubmitting ? null : onBack,
                    child: const Text('رجوع'),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                flex: 2,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: isLast
                        ? DriverColors.available
                        : DriverColors.primary,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: state.isSubmitting
                      ? null
                      : !isLast
                      ? onNext
                      : canSubmit
                      ? onSubmit
                      : null,
                  child: state.isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          isLast
                              ? (isRegister ? 'إرسال' : 'ابعت التعديل')
                              : 'التالي',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReasonBanner extends StatelessWidget {
  const _ReasonBanner({required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.red.shade100),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: DriverColors.danger),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'سبب الرفض: $reason',
              style: const TextStyle(
                color: DriverColors.danger,
                fontWeight: FontWeight.w600,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks for the new code after "ابعت كود جديد".
class _NewCodeDialog extends StatefulWidget {
  const _NewCodeDialog({required this.phone});

  final String phone;

  @override
  State<_NewCodeDialog> createState() => _NewCodeDialogState();
}

class _NewCodeDialogState extends State<_NewCodeDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final valid = RegExp(r'^\d{6}$').hasMatch(_controller.text);
    return AlertDialog(
      title: const Text('اكتب الكود الجديد'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'بعتنا كود جديد على ${widget.phone}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: DriverColors.muted),
          ),
          const SizedBox(height: 12),
          Directionality(
            textDirection: TextDirection.ltr,
            child: TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, letterSpacing: 6),
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(counterText: ''),
            ),
          ),
          if (kDebugMode)
            const Text(
              'وضع التجربة: شوف devCode في الـ log',
              style: TextStyle(fontSize: 11, color: DriverColors.muted),
            ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: valid
              ? () => Navigator.of(context).pop(_controller.text)
              : null,
          child: const Text('تمام'),
        ),
      ],
    );
  }
}

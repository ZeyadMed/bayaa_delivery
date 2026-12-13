import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/local/session_manager.dart';
import '../../../shared/data/driver_api.dart';
import '../../../shared/models/driver_model.dart';
import '../../../shared/services/driver_push_handler.dart';
import '../../../shared/utils/formatters.dart';
import '../../data/freelance_api.dart';
import '../../models/freelance_document.dart';
import '../../models/register_args.dart';
import '../../services/freelance_session.dart';

/// The typed fields of the form, trimmed.
class FreelanceFields {
  final String fullName;
  final String nationalId;
  final String? vehicleType;
  final String vehiclePlate;

  const FreelanceFields({
    required this.fullName,
    required this.nationalId,
    required this.vehicleType,
    required this.vehiclePlate,
  });
}

class FreelanceFormState extends Equatable {
  /// 0: personal data, 1: vehicle, 2: documents.
  final int step;
  final Map<FreelanceDocument, File> photos;
  final bool isSubmitting;

  /// Upload progress 0..1 while submitting, null when unknown.
  final double? progress;
  final String? errorMessage;

  /// A submit failed: offer to send a new code (it may have expired).
  final bool submitFailed;
  final bool isResendingCode;

  /// One-shot success, shown when [doneTick] changes.
  final String? doneMessage;
  final int doneTick;

  /// The code to resend has been sent: ask for it when [codeSentTick]
  /// changes.
  final int codeSentTick;

  const FreelanceFormState({
    this.step = 0,
    this.photos = const {},
    this.isSubmitting = false,
    this.progress,
    this.errorMessage,
    this.submitFailed = false,
    this.isResendingCode = false,
    this.doneMessage,
    this.doneTick = 0,
    this.codeSentTick = 0,
  });

  FreelanceFormState copyWith({
    int? step,
    Map<FreelanceDocument, File>? photos,
    bool? isSubmitting,
    double? progress,
    bool clearProgress = false,
    String? errorMessage,
    bool clearError = false,
    bool? submitFailed,
    bool? isResendingCode,
    String? doneMessage,
    int? doneTick,
    int? codeSentTick,
  }) => FreelanceFormState(
    step: step ?? this.step,
    photos: photos ?? this.photos,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    progress: clearProgress ? null : progress ?? this.progress,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    submitFailed: submitFailed ?? this.submitFailed,
    isResendingCode: isResendingCode ?? this.isResendingCode,
    doneMessage: doneMessage ?? this.doneMessage,
    doneTick: doneTick ?? this.doneTick,
    codeSentTick: codeSentTick ?? this.codeSentTick,
  );

  @override
  List<Object?> get props => [
    step,
    photos,
    isSubmitting,
    progress,
    errorMessage,
    submitFailed,
    isResendingCode,
    doneMessage,
    doneTick,
    codeSentTick,
  ];
}

/// Sign-up (`register`, everything required) or editing a Pending /
/// Rejected account (`PUT documents`, only what changed).
class FreelanceFormCubit extends Cubit<FreelanceFormState> {
  FreelanceFormCubit(
    this._api,
    this._driverApi, {
    RegisterArgs? register,
    this.initial,
  }) : _register = register,
       _code = register?.code,
       super(const FreelanceFormState());

  final FreelanceApi _api;
  final DriverApi _driverApi;
  final RegisterArgs? _register;

  /// The account being edited (null when registering).
  final DriverModel? initial;
  String? _code;

  static const int stepsCount = 3;

  bool get isRegister => _register != null;

  String? get phoneNumber => _register?.phoneNumber ?? initial?.phoneNumber;

  // ------------------------------------------------------------ Validation

  static String? validateName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'اكتب اسمك بالكامل';
    if (v.length > 200) return 'الاسم طويل أوي';
    return null;
  }

  static String normalizeNationalId(String value) =>
      normalizeDigits(value).replaceAll(RegExp(r'\s'), '');

  static String? validateNationalId(String? value) {
    final v = normalizeNationalId(value ?? '');
    if (v.isEmpty) return 'اكتب الرقم القومي';
    if (!RegExp(r'^\d{14}$').hasMatch(v)) {
      return 'الرقم القومي لازم يكون 14 رقم';
    }
    return null;
  }

  static String? validateVehicleType(String? value) =>
      (value == null || value.trim().isEmpty) ? 'اختار نوع المركبة' : null;

  static String? validatePlate(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'اكتب رقم اللوحة';
    if (v.length > 50) return 'رقم اللوحة طويل أوي';
    return null;
  }

  // ----------------------------------------------------------------- Steps

  void goToStep(int step) {
    if (step < 0 || step >= stepsCount || state.isSubmitting) return;
    emit(state.copyWith(step: step, clearError: true));
  }

  void setPhoto(FreelanceDocument doc, File file) => emit(
    state.copyWith(photos: {...state.photos, doc: file}, clearError: true),
  );

  /// Register: all 7 photos picked.
  bool get hasAllPhotos =>
      FreelanceDocument.values.every(state.photos.containsKey);

  /// Edit mode: what differs from [initial].
  ({String? fullName, String? nationalId, String? vehicleType, String? plate})
  _changes(FreelanceFields f) {
    final d = initial;
    String? diff(String value, String? old) =>
        value.isNotEmpty && value != (old ?? '') ? value : null;
    return (
      fullName: diff(f.fullName, d?.fullName),
      nationalId: diff(f.nationalId, d?.nationalId),
      vehicleType: diff(f.vehicleType ?? '', d?.vehicleType),
      plate: diff(f.vehiclePlate, d?.vehiclePlate),
    );
  }

  bool hasChanges(FreelanceFields f) {
    if (state.photos.isNotEmpty) return true;
    final c = _changes(f);
    return c.fullName != null ||
        c.nationalId != null ||
        c.vehicleType != null ||
        c.plate != null;
  }

  // ---------------------------------------------------------------- Submit

  Future<void> submit(FreelanceFields fields) async {
    if (state.isSubmitting) return;
    if (isRegister && !hasAllPhotos) {
      emit(state.copyWith(errorMessage: 'لازم تختار الـ 7 صور'));
      return;
    }
    if (!isRegister && !hasChanges(fields)) {
      emit(state.copyWith(errorMessage: 'مفيش حاجة اتغيّرت'));
      return;
    }
    emit(
      state.copyWith(isSubmitting: true, clearError: true, clearProgress: true),
    );
    isRegister ? await _submitRegister(fields) : await _submitEdit(fields);
  }

  void _onProgress(int sent, int total) {
    if (isClosed || total <= 0) return;
    emit(state.copyWith(progress: sent / total));
  }

  Future<void> _submitRegister(FreelanceFields f) async {
    final result = await _api.register(
      phoneNumber: _register!.phoneNumber,
      code: _code!,
      fullName: f.fullName,
      nationalId: f.nationalId,
      vehicleType: f.vehicleType!,
      vehiclePlate: f.vehiclePlate,
      photos: state.photos,
      onSendProgress: _onProgress,
    );
    if (isClosed) return;
    await result.fold(
      // 400 messages (duplicate phone / national ID, bad image, wrong code)
      // were already shown by ApiConsumer; keep them on screen too.
      (failure) async => _failed(failure.message),
      (driver) async {
        final token = driver.token;
        if (token == null) {
          _failed('السيرفر مارجّعش توكن، ادخل برقمك من الأول');
          return;
        }
        await SessionManager.saveToken(token);
        FreelanceSession.update(driver);
        // For the "تم قبول حسابك" push.
        DriverPushHandler.registerDeviceToken();
        emit(
          state.copyWith(
            isSubmitting: false,
            clearProgress: true,
            doneMessage: 'اتبعت طلبك، هنراجعه ونبلّغك',
            doneTick: state.doneTick + 1,
          ),
        );
      },
    );
  }

  Future<void> _submitEdit(FreelanceFields f) async {
    final c = _changes(f);
    final result = await _api.updateDocuments(
      fullName: c.fullName,
      nationalId: c.nationalId,
      vehicleType: c.vehicleType,
      vehiclePlate: c.plate,
      photos: state.photos,
      onSendProgress: _onProgress,
    );
    if (isClosed) return;
    await result.fold((failure) async => _failed(failure.message), (
      response,
    ) async {
      final driver = response.driver;
      if (driver != null) {
        FreelanceSession.update(driver);
      } else {
        // Rejected went back to Pending: read the fresh status.
        final profile = await _driverApi.getProfile();
        profile.fold((_) {}, FreelanceSession.update);
      }
      if (isClosed) return;
      emit(
        state.copyWith(
          isSubmitting: false,
          clearProgress: true,
          doneMessage: response.message ?? 'اتبعتت بياناتك للمراجعة',
          doneTick: state.doneTick + 1,
        ),
      );
    });
  }

  void _failed(String message) => emit(
    state.copyWith(
      isSubmitting: false,
      clearProgress: true,
      errorMessage: message,
      submitFailed: true,
    ),
  );

  // ------------------------------------------------------- Code (register)

  /// The code may expire while the photos are picked: send a new one. The
  /// screen asks for it when [FreelanceFormState.codeSentTick] changes.
  Future<void> resendCode() async {
    final phone = _register?.phoneNumber;
    if (phone == null || state.isResendingCode) return;
    emit(state.copyWith(isResendingCode: true, clearError: true));
    final result = await _driverApi.sendOtp(phone);
    if (isClosed) return;
    result.fold(
      // 429 (cooldown) was shown by ApiConsumer.
      (failure) => emit(
        state.copyWith(isResendingCode: false, errorMessage: failure.message),
      ),
      (_) => emit(
        state.copyWith(
          isResendingCode: false,
          codeSentTick: state.codeSentTick + 1,
        ),
      ),
    );
  }

  void setCode(String code) {
    _code = normalizeDigits(code).trim();
    emit(state.copyWith(clearError: true, submitFailed: false));
  }
}

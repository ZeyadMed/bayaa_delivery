import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/local/session_manager.dart';
import '../../../shared/data/driver_api.dart';
import '../../../shared/services/driver_events.dart';

class ProfileState extends Equatable {
  final bool isUploading;

  /// One-shot result message, shown when [messageTick] changes.
  final String? message;
  final bool messageIsError;
  final int messageTick;

  const ProfileState({
    this.isUploading = false,
    this.message,
    this.messageIsError = false,
    this.messageTick = 0,
  });

  @override
  List<Object?> get props => [
    isUploading,
    message,
    messageIsError,
    messageTick,
  ];
}

/// Photo upload + logout. The driver data itself comes from [HomeCubit].
class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(this._api) : super(const ProfileState());

  final DriverApi _api;

  static const int maxImageBytes = 5 * 1024 * 1024;
  static const List<String> allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];

  Future<void> updateImage(File image) async {
    if (state.isUploading) return;
    final ext = image.path.split('.').last.toLowerCase();
    if (!allowedExtensions.contains(ext)) {
      return _message('الصورة لازم تكون jpg أو png أو webp', isError: true);
    }
    if (await image.length() > maxImageBytes) {
      return _message('الصورة أكبر من 5 ميجا، اختار صورة أصغر', isError: true);
    }
    emit(ProfileState(isUploading: true, messageTick: state.messageTick));
    final result = await _api.updateProfileImage(image);
    if (isClosed) return;
    result.fold(
      // ApiConsumer already shows the server message.
      (_) => emit(ProfileState(messageTick: state.messageTick)),
      (_) {
        DriverEvents.emit(const ProfileChanged());
        _message('اتغيّرت الصورة');
      },
    );
  }

  /// There's no logout endpoint: clear the local session (token, location
  /// tracking...). The router then goes to the login screen.
  Future<void> logout() => SessionManager.clearSession();

  void _message(String text, {bool isError = false}) => emit(
    ProfileState(
      message: text,
      messageIsError: isError,
      messageTick: state.messageTick + 1,
    ),
  );
}

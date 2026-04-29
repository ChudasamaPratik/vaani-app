import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../services/api_service.dart';
import '../../../../services/secure_storage_service.dart';
import '../../../../services/socket_service.dart';
import '../../data/models/user_model.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final String? errorMessage;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.errorMessage,
  });

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    String? errorMessage,
  }) =>
      AuthState(
        status: status ?? this.status,
        user: user ?? this.user,
        errorMessage: errorMessage ?? this.errorMessage,
      );
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._ref) : super(const AuthState());

  final Ref _ref;
  static const _uuid = Uuid();

  // ── Register ────────────────────────────────────────────────
  Future<void> register({
    required String username,
    required String email,
    required String phone,
  }) async {
    state = state.copyWith(status: AuthStatus.loading);
    try {
      await _ref.read(apiServiceProvider).post('/auth/register', data: {
        'username': username,
        'email': email,
        'phone': phone,
      });
      state = state.copyWith(status: AuthStatus.unauthenticated);
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: _parseError(e),
      );
    }
  }

  // ── Send OTP ─────────────────────────────────────────────────
  Future<void> sendOtp(String email) async {
    state = state.copyWith(status: AuthStatus.loading);
    try {
      await _ref
          .read(apiServiceProvider)
          .post('/auth/send-otp', data: {'email': email});
      state = state.copyWith(status: AuthStatus.unauthenticated);
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: _parseError(e),
      );
    }
  }

  // ── Verify OTP ───────────────────────────────────────────────
  Future<void> verifyOtp(String email, String otp) async {
    state = state.copyWith(status: AuthStatus.loading);
    try {
      final deviceId   = await _getOrCreateDeviceId();
      final deviceInfo = await _getDeviceInfo();

      final res = await _ref.read(apiServiceProvider).post(
        '/auth/verify-otp',
        data: {
          'email':      email,
          'otp':        otp,
          'deviceId':   deviceId,
          'deviceName': deviceInfo['deviceName'],
          'deviceType': deviceInfo['deviceType'],
        },
      );

      final data = res.data['data'] as Map<String, dynamic>;
      await _ref
          .read(secureStorageProvider)
          .saveAccessToken(data['accessToken'] as String);
      await _ref
          .read(secureStorageProvider)
          .saveRefreshToken(data['refreshToken'] as String);

      _ref
          .read(socketServiceProvider)
          .connect(data['accessToken'] as String);

      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: UserModel.fromJson(data['user'] as Map<String, dynamic>),
      );
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: _parseError(e),
      );
    }
  }

  // ── Check Auth (splash) ──────────────────────────────────────
  Future<void> checkAuth() async {
    final isLoggedIn =
    await _ref.read(secureStorageProvider).isLoggedIn();
    if (isLoggedIn) {
      try {
        final res =
        await _ref.read(apiServiceProvider).get('/users/me');
        final user = UserModel.fromJson(
          res.data['data']['user'] as Map<String, dynamic>,
        );
        final token =
        await _ref.read(secureStorageProvider).getAccessToken();
        _ref.read(socketServiceProvider).connect(token!);
        state = state.copyWith(
          status: AuthStatus.authenticated,
          user: user,
        );
      } catch (_) {
        await _ref.read(secureStorageProvider).clearAll();
        state =
        const AuthState(status: AuthStatus.unauthenticated);
      }
    } else {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  // ── Logout ───────────────────────────────────────────────────
  Future<void> logout() async {
    try {
      await _ref.read(apiServiceProvider).post('/auth/logout');
    } catch (_) {}
    _ref.read(socketServiceProvider).disconnect();
    await _ref.read(secureStorageProvider).clearAll();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  // ── Helpers ──────────────────────────────────────────────────
  Future<String> _getOrCreateDeviceId() async {
    final storage = _ref.read(secureStorageProvider);
    String? id = await storage.getDeviceId();
    if (id == null) {
      id = _uuid.v4();
      await storage.saveDeviceId(id);
    }
    return id;
  }

  Future<Map<String, String>> _getDeviceInfo() async {
    final plugin = DeviceInfoPlugin();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final info = await plugin.androidInfo;
      return {
        'deviceName': '${info.brand} ${info.model}',
        'deviceType': 'android',
      };
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      final info = await plugin.iosInfo;
      return {
        'deviceName': info.utsname.machine,
        'deviceType': 'ios',
      };
    }
    return {'deviceName': 'Unknown Device', 'deviceType': 'android'};
  }

  String _parseError(dynamic e) {
    final str = e.toString();
    // Try to extract backend message from DioException
    if (str.contains('"message"')) {
      try {
        final start = str.indexOf('"message":"') + 11;
        final end   = str.indexOf('"', start);
        if (start > 10 && end > start) return str.substring(start, end);
      } catch (_) {}
    }
    return str
        .replaceAll('DioException [bad response]:', '')
        .replaceAll('Exception:', '')
        .trim();
  }
}

final authProvider =
StateNotifierProvider<AuthNotifier, AuthState>(
      (ref) => AuthNotifier(ref),
);
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/storage/app_storage.dart';
import '../../data/models/staff_models.dart';
import '../../data/repositories/staff_repository.dart';

class AuthState {
  const AuthState({
    this.user,
    this.isInitialized = false,
  });

  final StaffUser? user;
  final bool isInitialized;

  bool get isAuthenticated => user != null;
  StaffShop? get shop => user?.shop;

  AuthState copyWith({
    StaffUser? user,
    bool clearUser = false,
    bool? isInitialized,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isInitialized: isInitialized ?? this.isInitialized,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier({
    required StaffRepository repository,
    required AppStorage storage,
  })  : _repository = repository,
        _storage = storage,
        super(const AuthState()) {
    restoreSession();
  }

  final StaffRepository _repository;
  final AppStorage _storage;

  Future<void> restoreSession() async {
    final token = await _storage.getStaffToken();
    if (token == null || token.isEmpty) {
      state = const AuthState(user: null, isInitialized: true);
      return;
    }

    try {
      final user = await _repository.fetchMe();
      state = AuthState(user: user, isInitialized: true);
    } catch (_) {
      await _storage.clearStaffToken();
      state = const AuthState(user: null, isInitialized: true);
    }
  }

  Future<StaffUser> login({
    required String email,
    required String password,
  }) async {
    final result = await _repository.login(email: email, password: password);
    await _storage.saveStaffToken(result.token);
    state = AuthState(user: result.user, isInitialized: true);
    return result.user;
  }

  Future<StaffUser> registerOwner({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String shopName,
    String? shopSlug,
    required String shopType,
    String timezone = 'UTC',
    String? address,
    List<Map<String, dynamic>> queues = const [],
    List<Map<String, dynamic>> services = const [],
  }) async {
    final result = await _repository.registerOwner(
      name: name,
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
      shopName: shopName,
      shopSlug: shopSlug,
      shopType: shopType,
      timezone: timezone,
      address: address,
      queues: queues,
      services: services,
    );
    await _storage.saveStaffToken(result.token);
    state = AuthState(user: result.user, isInitialized: true);
    return result.user;
  }

  void setShop(StaffShop shop) {
    final current = state.user;
    if (current == null) return;
    state = state.copyWith(user: current.copyWith(shop: shop));
  }

  void handleUnauthorized() {
    state = const AuthState(user: null, isInitialized: true);
  }

  Future<void> logout() async {
    try {
      await _repository.logout();
    } catch (_) {
      // Clear local token even if server session already expired
    } finally {
      await _storage.clearStaffToken();
      state = const AuthState(user: null, isInitialized: true);
    }
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final notifier = AuthNotifier(
    repository: ref.watch(staffRepositoryProvider),
    storage: ref.watch(appStorageProvider),
  );

  ref.listen<int>(unauthorizedSignalProvider, (prev, next) {
    if (prev != null && next > prev) {
      notifier.handleUnauthorized();
    }
  });

  return notifier;
});

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/server_address.dart';
import 'package:sissi_billing_owner/core/storage/local_store.dart';

@immutable
class AuthState {
  const AuthState({
    required this.serverUrl,
    this.token,
    this.user,
    this.tenant,
    this.suspendedMessage,
    this.mustChangePassword = false,
  });

  final String serverUrl;
  final String? token;
  final User? user;
  final Tenant? tenant;

  /// Pesan server bila rental ditangguhkan (403). Tidak disimpan.
  final String? suspendedMessage;

  /// Login terakhir memakai password bawaan/lemah → wajib ganti.
  final bool mustChangePassword;

  bool get loggedIn => token != null && user != null;
  bool get isOwner => user?.role == 'owner';

  /// Salinan read-only dari server di rental: hanya bisa dipantau.
  bool get isMirror => tenant?.syncMode == 'mirror';

  /// Akun tim Sissi, bukan rental: halamannya hanya ada di web.
  bool get isPlatformOnly =>
      (user?.isPlatformAdmin ?? false) && (tenant?.isPlatform ?? false);
}

final authProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

/// Dipasang di akar aplikasi: buang seluruh state (cache data, WebSocket,
/// halaman) saat akun berganti, supaya data satu akun tidak terbawa ke akun
/// berikutnya.
final sessionResetProvider = Provider<VoidCallback>((ref) => () {});

class AuthController extends Notifier<AuthState> {
  LocalStore get _store => ref.read(localStoreProvider);

  @override
  AuthState build() {
    final server = _store.serverUrl ?? defaultServerUrl;
    final raw = _store.auth;
    if (raw == null) return AuthState(serverUrl: server);
    try {
      return AuthState(
        serverUrl: server,
        token: raw['token'] as String,
        user: User.fromJson(raw['user'] as Map<String, dynamic>),
        tenant: raw['tenant'] == null
            ? null
            : Tenant.fromJson(raw['tenant'] as Map<String, dynamic>),
        mustChangePassword: raw['must_change'] as bool? ?? false,
      );
    } on Object {
      return AuthState(serverUrl: server);
    }
  }

  Future<void> _set(AuthState s) {
    state = s;
    return _store.setAuth(
      s.token == null || s.user == null
          ? null
          : {
              'token': s.token,
              'user': s.user!.toJson(),
              'tenant': s.tenant?.toJson(),
              'must_change': s.mustChangePassword,
            },
    );
  }

  AuthState _copy({
    User? user,
    Tenant? tenant,
    bool? mustChange,
    String? suspended,
  }) => AuthState(
    serverUrl: state.serverUrl,
    token: state.token,
    user: user ?? state.user,
    tenant: tenant ?? state.tenant,
    mustChangePassword: mustChange ?? state.mustChangePassword,
    suspendedMessage: suspended,
  );

  Future<void> signIn(LoginResponse res) async {
    final reset = ref.read(sessionResetProvider);
    await _set(
      AuthState(
        serverUrl: state.serverUrl,
        token: res.token,
        user: res.user,
        tenant: res.tenant,
        mustChangePassword: res.mustChangePassword,
      ),
    );
    reset();
  }

  Future<void> signOut() async {
    if (state.token == null) return;
    final reset = ref.read(sessionResetProvider);
    await _set(AuthState(serverUrl: state.serverUrl));
    reset();
  }

  /// Ganti server hanya dari layar masuk. Null = kembali ke server internet.
  Future<void> setServer(String? url) async {
    await _store.setServerUrl(url);
    state = AuthState(serverUrl: url ?? defaultServerUrl);
  }

  void clearMustChange() => _set(_copy(mustChange: false));

  /// Profil & rental terbaru dari `GET /auth/me`.
  void updateMe(User user, Tenant? tenant) => _set(
    _copy(
      user: user,
      tenant: tenant,
      suspended: tenant?.status == 'suspended' ? state.suspendedMessage : null,
    ),
  );

  void markSuspended(String message) {
    final t = state.tenant;
    _set(
      _copy(
        tenant: t == null
            ? null
            : Tenant.fromJson({...t.toJson(), 'status': 'suspended'}),
        suspended: message,
      ),
    );
  }

  void patchTenant(Map<String, dynamic> patch) {
    final t = state.tenant;
    if (t == null) return;
    _set(
      _copy(
        tenant: Tenant.fromJson({...t.toJson(), ...patch}),
        suspended: state.suspendedMessage,
      ),
    );
  }
}

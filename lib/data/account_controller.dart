import 'dart:async';

import 'package:material_ui/material_ui.dart' show ChangeNotifier;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'database.dart';
import 'supabase_remote_store.dart';
import 'sync_service.dart';

/// Login state and the sync that runs while logged in.
class AccountController extends ChangeNotifier {
  AccountController(this.db, this.client) {
    _authSub = client.auth.onAuthStateChange.listen((_) => _onAuthChanged());
    _onAuthChanged();
  }

  final AppDatabase db;
  final SupabaseClient client;
  late final StreamSubscription<AuthState> _authSub;

  SyncService? sync;

  User? get user => client.auth.currentUser;
  bool get loggedIn => user != null;

  void _onAuthChanged() {
    final u = user;
    if (u == null) {
      sync?.dispose();
      sync = null;
    } else if (sync?.userId != u.id) {
      sync?.dispose();
      sync = SyncService(db, SupabaseRemoteStore(client), userId: u.id)
        ..addListener(notifyListeners)
        ..startAutoSync();
      unawaited(sync!.sync());
    }
    notifyListeners();
  }

  Future<void> signIn(String email, String password) =>
      client.auth.signInWithPassword(email: email.trim(), password: password);

  Future<void> signUp(String email, String password) async {
    final res = await client.auth.signUp(email: email.trim(), password: password);
    if (res.session == null) {
      // Email confirmation is on in Supabase: the person must open the email first.
      throw const AuthException('confirm-email');
    }
  }

  Future<void> signOut() => client.auth.signOut();

  @override
  void dispose() {
    _authSub.cancel();
    sync?.dispose();
    super.dispose();
  }
}

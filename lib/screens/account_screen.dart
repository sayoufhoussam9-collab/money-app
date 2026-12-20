import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import '../data/account_controller.dart';
import '../data/sync_service.dart';
import '../l10n/app_localizations.dart';
import '../theme.dart';

/// Log in / create an account, or (when logged in) see sync status and log out.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key, required this.account});

  final AccountController account;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.account)),
      body: ListenableBuilder(
        listenable: account,
        builder: (context, _) => account.loggedIn ? _SyncStatus(account: account) : _LoginForm(account: account),
      ),
    );
  }
}

class _LoginForm extends StatefulWidget {
  const _LoginForm({required this.account});

  final AccountController account;

  @override
  State<_LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<_LoginForm> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _newAccount = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_newAccount) {
        await widget.account.signUp(_email.text, _password.text);
      } else {
        await widget.account.signIn(_email.text, _password.text);
      }
    } on AuthException catch (e) {
      _error = e.message == 'confirm-email'
          ? l.confirmEmail
          : (e.code == 'invalid_credentials' ? l.loginFailed : l.errorGeneric(e.message));
    } catch (e) {
      _error = l.errorGeneric('$e');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Icon(Icons.cloud_outlined, size: 64, color: theme.colorScheme.primary),
        const SizedBox(height: 12),
        Text(l.accountSubtitleOff, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 24),
        TextField(
          key: const Key('emailField'),
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(labelText: l.email, border: const OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('passwordField'),
          controller: _password,
          obscureText: true,
          textDirection: TextDirection.ltr,
          autofillHints: [_newAccount ? AutofillHints.newPassword : AutofillHints.password],
          decoration: InputDecoration(labelText: l.password, border: const OutlineInputBorder()),
          onSubmitted: (_) => _submit(),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: AppColors.expense)),
        ],
        const SizedBox(height: 20),
        FilledButton(
          key: const Key('submitLogin'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(_newAccount ? l.createAccount : l.logIn, style: const TextStyle(fontSize: 18)),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _busy ? null : () => setState(() => _newAccount = !_newAccount),
          child: Text(_newAccount ? l.haveAccount : l.noAccount),
        ),
      ],
    );
  }
}

class _SyncStatus extends StatelessWidget {
  const _SyncStatus({required this.account});

  final AccountController account;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final sync = account.sync;
    final locale = Localizations.localeOf(context).languageCode;

    final String status;
    final Color color;
    if (sync == null || sync.state == SyncState.syncing) {
      status = l.syncing;
      color = theme.colorScheme.onSurfaceVariant;
    } else if (sync.state == SyncState.error) {
      status = sync.isPermissionError ? l.syncErrorSetup : l.syncError;
      color = AppColors.expense;
    } else if (sync.lastSyncedAt != null) {
      status = l.syncedAt(DateFormat('HH:mm', locale).format(sync.lastSyncedAt!));
      color = AppColors.income;
    } else {
      status = l.notSyncedYet;
      color = theme.colorScheme.onSurfaceVariant;
    }

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Icon(Icons.cloud_done_outlined, size: 64, color: theme.colorScheme.primary),
        const SizedBox(height: 12),
        Text(l.loggedInAs(account.user?.email ?? ''), textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(status, key: const Key('syncStatus'), textAlign: TextAlign.center, style: TextStyle(color: color)),
        if (sync != null && sync.state == SyncState.error && sync.lastError != null) ...[
          const SizedBox(height: 8),
          SelectableText(
            '${sync.lastError}',
            key: const Key('syncErrorDetails'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: sync == null || sync.state == SyncState.syncing ? null : sync.sync,
          icon: const Icon(Icons.sync),
          label: Text(l.syncNow),
        ),
        const SizedBox(height: 32),
        OutlinedButton.icon(
          onPressed: account.signOut,
          icon: const Icon(Icons.logout),
          label: Text(l.logOut),
        ),
        const SizedBox(height: 8),
        Text(l.logOutNote, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

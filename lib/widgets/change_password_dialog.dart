import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../utils/password_rules.dart';

/// Shown at sign-in when an account still has a shared starter password.
/// Returns true once a new password is saved, false if the person cancels.
Future<bool> showChooseNewPassword(
  BuildContext context, {
  required String accessToken,
  required String currentPassword,
}) async {
  final changed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => ChangePasswordDialog(accessToken: accessToken, currentPassword: currentPassword),
  );
  return changed ?? false;
}

class ChangePasswordDialog extends StatefulWidget {
  final String accessToken;
  final String currentPassword;
  final AuthService? authService;

  const ChangePasswordDialog({
    super.key,
    required this.accessToken,
    required this.currentPassword,
    this.authService,
  });

  @override
  State<ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<ChangePasswordDialog> {
  late final AuthService _authService = widget.authService ?? AuthService();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscure = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final password = _newController.text;
    final problem = newPasswordProblem(password) ??
        (password != _confirmController.text ? "The passwords don't match" : null);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final response = await _authService.changePassword(
      accessToken: widget.accessToken,
      currentPassword: widget.currentPassword,
      newPassword: password,
    );
    if (!mounted) return;
    if (response.containsKey('error')) {
      setState(() {
        _saving = false;
        _error = response['error'].toString();
      });
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Choose your own password'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Your account still has its starter password. Choose a new one to keep your information private.'),
              const SizedBox(height: 16),
              TextField(
                controller: _newController,
                obscureText: _obscure,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'New password',
                  helperText: 'At least $minPasswordLength characters',
                  suffixIcon: IconButton(
                    tooltip: _obscure ? 'Show password' : 'Hide password',
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 18),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _confirmController,
                obscureText: _obscure,
                onSubmitted: (_) => _saving ? null : _save(),
                decoration: InputDecoration(labelText: 'Confirm new password', errorText: _error, errorMaxLines: 3),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Save and continue'),
        ),
      ],
    );
  }
}

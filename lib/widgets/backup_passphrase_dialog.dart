import 'package:flutter/material.dart';
import '../data/app_repository.dart';
import '../data/backup_crypto.dart';
import '../theme/app_theme.dart';

/// Asks for a new passphrase and returns the encrypted backup, or null if cancelled.
Future<String?> showEncryptBackupDialog(BuildContext context, AppRepository repository) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _BackupPassphraseDialog(
      isExport: true,
      onSubmit: repository.exportEncryptedBackup,
    ),
  );
}

/// Restores an encrypted backup after asking for its passphrase, or an older
/// plain JSON backup directly. Returns null if the user cancelled.
Future<bool?> restoreBackupContent(
  BuildContext context,
  AppRepository repository,
  String content,
) async {
  if (!BackupCrypto.isEncrypted(content)) return repository.restoreFromBackupJson(content);

  final plainText = await showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _BackupPassphraseDialog(
      isExport: false,
      onSubmit: (passphrase) => BackupCrypto.decrypt(content, passphrase),
    ),
  );
  return plainText == null ? null : repository.restoreFromBackupJson(plainText);
}

class _BackupPassphraseDialog extends StatefulWidget {
  final bool isExport;

  /// Encrypts or decrypts with the passphrase; the dialog closes with the result.
  final Future<String> Function(String passphrase) onSubmit;

  const _BackupPassphraseDialog({required this.isExport, required this.onSubmit});

  @override
  State<_BackupPassphraseDialog> createState() => _BackupPassphraseDialogState();
}

class _BackupPassphraseDialogState extends State<_BackupPassphraseDialog> {
  final _passphrase = TextEditingController();
  final _confirmation = TextEditingController();
  String? _passphraseError;
  String? _confirmationError;
  bool _visible = false;
  bool _busy = false;

  @override
  void dispose() {
    _passphrase.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _clearErrors() {
    if (_passphraseError != null || _confirmationError != null) {
      setState(() => _passphraseError = _confirmationError = null);
    }
  }

  Future<void> _submit() async {
    if (_busy) return;
    final passphrase = _passphrase.text;
    if (widget.isExport) {
      if (passphrase.length < BackupCrypto.minPassphraseLength) {
        setState(() => _passphraseError = 'Use at least ${BackupCrypto.minPassphraseLength} characters');
        return;
      }
      if (passphrase != _confirmation.text) {
        setState(() => _confirmationError = 'The passphrases don\'t match');
        return;
      }
    } else if (passphrase.isEmpty) {
      setState(() => _passphraseError = 'Enter the passphrase');
      return;
    }

    setState(() => _busy = true);
    try {
      final result = await widget.onSubmit(passphrase);
      if (mounted) Navigator.pop(context, result);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _passphraseError = widget.isExport
            ? 'Couldn\'t encrypt the backup. Try again.'
            : 'Wrong passphrase, or the file is damaged';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isExport = widget.isExport;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(isExport ? 'ENCRYPT BACKUP' : 'UNLOCK BACKUP', style: AppTypography.title(size: 16)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isExport
                    ? 'Choose a passphrase to protect this backup. Several random words work well. You\'ll need it to restore the file.'
                    : 'Enter the passphrase you chose when you exported this backup.',
                style: AppTypography.body(size: 13, color: Colors.white70),
              ),
              if (isExport) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: AppColors.errorRed, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'A lost passphrase cannot be recovered. Without it, nobody can open this backup, including you.',
                        style: AppTypography.body(size: 13, color: Colors.white).copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              _field(
                controller: _passphrase,
                label: 'Passphrase',
                error: _passphraseError,
                autofocus: true,
                action: isExport ? TextInputAction.next : TextInputAction.done,
              ),
              if (isExport) ...[
                const SizedBox(height: 12),
                _field(
                  controller: _confirmation,
                  label: 'Repeat passphrase',
                  error: _confirmationError,
                  action: TextInputAction.done,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text('CANCEL', style: AppTypography.title(size: 13, color: Colors.white60)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text(isExport ? 'EXPORT' : 'RESTORE', style: AppTypography.title(size: 13, color: Colors.black)),
          ),
        ],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String? error,
    required TextInputAction action,
    bool autofocus = false,
  }) {
    return TextField(
      controller: controller,
      autofocus: autofocus,
      enabled: !_busy,
      obscureText: !_visible,
      enableSuggestions: false,
      autocorrect: false,
      textInputAction: action,
      onChanged: (_) => _clearErrors(),
      onSubmitted: action == TextInputAction.done ? (_) => _submit() : null,
      style: AppTypography.body(size: 15, color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        errorText: error,
        errorMaxLines: 2,
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        suffixIcon: IconButton(
          tooltip: _visible ? 'Hide passphrase' : 'Show passphrase',
          icon: Icon(_visible ? Icons.visibility_off : Icons.visibility, color: Colors.white60, size: 20),
          onPressed: () => setState(() => _visible = !_visible),
        ),
      ),
    );
  }
}

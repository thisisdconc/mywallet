import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/backup_service.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
import 'lock_screen.dart';

class SettingsScreen extends StatefulWidget {
  final VoidCallback onDataChanged;

  const SettingsScreen({super.key, required this.onDataChanged});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _hasPin = false;
  bool _biometricSupported = false;
  bool _biometricEnabled = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadAuthState();
  }

  Future<void> _loadAuthState() async {
    final hasPin = await AuthService.instance.hasPin();
    final bioSupported = await AuthService.instance.isBiometricSupported();
    final bioEnabled = await AuthService.instance.isBiometricEnabled();
    if (mounted) {
      setState(() {
        _hasPin = hasPin;
        _biometricSupported = bioSupported;
        _biometricEnabled = bioEnabled;
      });
    }
  }

  Future<void> _setupOrChangePin() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LockScreen(
          mode: LockMode.setup,
          allowCancel: true,
          onSuccess: () {
            Navigator.of(context).pop();
          },
        ),
      ),
    );
    await _loadAuthState();
    if (mounted && _hasPin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PIN salvato con successo.')),
      );
    }
  }

  Future<void> _removePin() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Disattiva PIN'),
        content: const Text(
          'L\'app si aprirà senza richiedere PIN o impronta digitale. Continuare?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annulla'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.expense),
            child: const Text('Disattiva'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await AuthService.instance.removePin();
      await _loadAuthState();
    }
  }

  Future<void> _toggleBiometric(bool value) async {
    if (!_hasPin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Imposta prima un PIN per attivare l\'impronta.'),
        ),
      );
      return;
    }
    if (value) {
      final ok = await AuthService.instance.authenticateWithBiometrics();
      if (!ok) return;
    }
    await AuthService.instance.setBiometricEnabled(value);
    await _loadAuthState();
  }

  Future<void> _exportBackup() async {
    setState(() => _busy = true);
    try {
      await BackupService.instance.exportAndShare();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Errore esportazione: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importBackup() async {
    setState(() => _busy = true);
    try {
      final content = await BackupService.instance.pickBackupJson();
      if (content == null || !mounted) return;

      final mode = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Importa Backup'),
          content: const Text(
            'Vuoi aggiungere i record del backup a quelli attuali oppure sostituire tutti i dati esistenti?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annulla'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'merge'),
              child: const Text('Aggiungi'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'replace'),
              style: TextButton.styleFrom(foregroundColor: AppColors.expense),
              child: const Text('Sostituisci tutto'),
            ),
          ],
        ),
      );

      if (mode == null) return;
      final count = await DatabaseService.instance.importFromJson(
        content,
        replaceExisting: mode == 'replace',
      );
      widget.onDataChanged();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Importati $count movimenti con successo!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Errore importazione: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
        children: [
          const Text(
            'Impostazioni',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 20),

          const _SectionHeader('SICUREZZA'),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.pin_outlined,
                    color: AppColors.skyBlue,
                  ),
                  title: Text(_hasPin ? 'Cambia PIN' : 'Imposta PIN di blocco'),
                  subtitle: Text(
                    _hasPin
                        ? 'Blocco attivo all\'avvio dell\'app'
                        : 'Proteggi i tuoi dati con un PIN a 4 cifre',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _setupOrChangePin,
                ),
                if (_hasPin) ...[
                  const Divider(height: 1, color: AppColors.border),
                  ListTile(
                    leading: const Icon(
                      Icons.lock_open_rounded,
                      color: AppColors.expense,
                    ),
                    title: const Text('Disattiva PIN'),
                    onTap: _removePin,
                  ),
                ],
                if (_biometricSupported) ...[
                  const Divider(height: 1, color: AppColors.border),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.fingerprint_rounded,
                      color: AppColors.skyBlue,
                    ),
                    title: const Text('Sblocco con impronta'),
                    subtitle: const Text(
                      'Usa il sensore biometrico del dispositivo',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    value: _biometricEnabled,
                    activeThumbColor: AppColors.skyBlue,
                    onChanged: _toggleBiometric,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),

          const _SectionHeader('BACKUP LOCALE & CAMBIO DISPOSITIVO'),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.upload_file_rounded,
                    color: AppColors.income,
                  ),
                  title: const Text('Esporta dati (JSON)'),
                  subtitle: const Text(
                    'Salva o condividi il backup su Drive, file locali, ecc.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  trailing: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right_rounded),
                  onTap: _busy ? null : _exportBackup,
                ),
                const Divider(height: 1, color: AppColors.border),
                ListTile(
                  leading: const Icon(
                    Icons.download_rounded,
                    color: AppColors.skyBlue,
                  ),
                  title: const Text('Importa dati (JSON)'),
                  subtitle: const Text(
                    'Ripristina un backup da un altro dispositivo',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _busy ? null : _importBackup,
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          Center(
            child: Column(
              children: [
                Image.asset('img/icon.png', width: 48, height: 48),
                const SizedBox(height: 8),
                const Text(
                  'My Wallet',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  '100% locale • Nessun cloud • Solo Android',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}

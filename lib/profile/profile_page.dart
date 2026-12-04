import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../auth/auth_provider.dart';
import '../auth/auth_service.dart';
import 'user_profile.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.loadProfile,
    required this.saveProfile,
    required this.updatePassword,
    this.onAddClothing,
  });

  final Future<UserProfile> Function() loadProfile;
  final Future<void> Function(ProfileDetails before, ProfileDetails after)
  saveProfile;
  final UpdatePassword updatePassword;
  final VoidCallback? onAddClothing;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _form = GlobalKey<FormState>();
  final _birthday = TextEditingController();
  final _address = TextEditingController();
  final _postalCode = TextEditingController();
  final _city = TextEditingController();
  final _newPassword = TextEditingController();
  final _currentPassword = TextEditingController();
  late Future<UserProfile> _profile;
  late ProfileDetails _savedDetails;
  bool _busy = false;
  bool _needsCurrentPassword = false;
  String? _status;

  @override
  void initState() {
    super.initState();
    _profile = _load();
  }

  Future<UserProfile> _load() async {
    final profile = await widget.loadProfile();
    if (mounted) {
      _savedDetails = profile.details;
      _birthday.text = _formatDate(profile.details.birthday);
      _address.text = profile.details.address;
      _postalCode.text = profile.details.postalCode;
      _city.text = profile.details.city;
    }
    return profile;
  }

  static final _dateFormat = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$');
  static final _numeric = RegExp(r'^[0-9]+$');

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year.toString().padLeft(4, '0')}';

  DateTime? _parseDate(String text) {
    final match = _dateFormat.firstMatch(text.trim());
    if (match == null) return null;
    final day = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final year = int.parse(match[3]!);
    final date = DateTime.utc(year, month, day);
    if (year < 1 || date.day != day || date.month != month) return null;
    return date;
  }

  String? _validateDate(String? text) {
    final date = _parseDate(text ?? '');
    if (date == null) return 'Saisissez une date au format JJ/MM/AAAA.';
    if (date.isAfter(DateTime.now())) return 'Saisissez une date non future.';
    return null;
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final birthday = _parseDate(_birthday.text)!;
    final details = (
      birthday: birthday,
      address: _address.text.trim(),
      postalCode: _postalCode.text.trim(),
      city: _city.text.trim(),
    );
    final password = _newPassword.text;
    final currentPassword = _needsCurrentPassword && password.isNotEmpty
        ? _currentPassword.text
        : null;
    _currentPassword.clear();
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      final changed = details != _savedDetails;
      if (changed) {
        try {
          await widget.saveProfile(_savedDetails, details);
        } catch (_) {
          _status = 'Sauvegarde du profil non confirmée. Réessayez.';
          return;
        }
        if (!mounted) return;
        _savedDetails = details;
      }

      if (password.isEmpty) {
        _status = changed ? 'Profil enregistré.' : 'Aucune modification.';
        _needsCurrentPassword = false;
        return;
      }

      final saved = changed ? 'Profil enregistré. ' : '';
      try {
        await widget.updatePassword(password, currentPassword: currentPassword);
        if (!mounted) return;
        _newPassword.clear();
        _needsCurrentPassword = false;
        _status = '${saved}Mot de passe mis à jour.';
      } on FirebaseAuthException catch (error) {
        final String message;
        switch (error.code) {
          case 'requires-recent-login':
            _needsCurrentPassword = true;
            message = 'Confirmez votre mot de passe actuel pour continuer.';
          case 'wrong-password':
          case 'invalid-credential':
          case 'invalid-login-credentials':
            message = currentPassword != null
                ? 'Le mot de passe actuel est incorrect.'
                : 'Impossible de modifier le mot de passe. Réessayez.';
          case 'weak-password':
          case 'password-does-not-meet-requirements':
            message = 'Choisissez un mot de passe plus robuste.';
          default:
            message = 'Impossible de confirmer le changement du mot de passe.';
        }
        _status = '$saved$message';
      } catch (_) {
        _status =
            '${saved}Impossible de confirmer le changement du mot de passe.';
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      await context.read<AuthProvider>().signOut();
    } catch (_) {
      _status = 'Déconnexion impossible. Réessayez.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _birthday,
      _address,
      _postalCode,
      _city,
      _currentPassword,
      _newPassword,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: FutureBuilder<UserProfile>(
          future: _profile,
          builder: (context, snapshot) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              if (snapshot.connectionState != ConnectionState.done)
                const Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Chargement du profil',
                  ),
                )
              else if (snapshot.hasError) ...[
                const Text('Impossible de charger le profil.'),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() => _profile = _load()),
                  child: const Text('Réessayer'),
                ),
              ] else
                _buildForm(snapshot.data!),
              if (_status case final status?)
                Semantics(liveRegion: true, child: Text(status)),
              if (widget.onAddClothing != null)
                FilledButton.icon(
                  onPressed: _busy ? null : widget.onAddClothing,
                  icon: const Icon(Icons.add),
                  label: const Text('Ajouter un vêtement'),
                ),
              OutlinedButton(
                onPressed: _busy ? null : _logout,
                child: const Text('Se déconnecter'),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildForm(UserProfile profile) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        TextFormField(
          initialValue: profile.login,
          readOnly: true,
          decoration: const InputDecoration(labelText: 'Login'),
        ),
        TextFormField(
          controller: _newPassword,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !_busy,
          decoration: const InputDecoration(
            labelText: 'Nouveau mot de passe',
            hintText: 'Facultatif',
          ),
        ),
        if (_needsCurrentPassword)
          TextFormField(
            controller: _currentPassword,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            enabled: !_busy,
            decoration: const InputDecoration(labelText: 'Mot de passe actuel'),
            validator: (value) => _newPassword.text.isNotEmpty && value!.isEmpty
                ? 'Saisissez votre mot de passe actuel.'
                : null,
          ),
        TextFormField(
          controller: _birthday,
          enabled: !_busy,
          keyboardType: TextInputType.datetime,
          decoration: const InputDecoration(
            labelText: 'Anniversaire',
            hintText: 'JJ/MM/AAAA',
          ),
          validator: _validateDate,
        ),
        TextFormField(
          controller: _address,
          enabled: !_busy,
          decoration: const InputDecoration(labelText: 'Adresse'),
          validator: (value) =>
              value!.trim().isEmpty ? 'Saisissez une adresse.' : null,
        ),
        TextFormField(
          controller: _postalCode,
          enabled: !_busy,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(labelText: 'Code postal'),
          validator: (value) => _numeric.hasMatch(value ?? '')
              ? null
              : 'Saisissez un code postal en chiffres.',
        ),
        TextFormField(
          controller: _city,
          enabled: !_busy,
          decoration: const InputDecoration(labelText: 'Ville'),
          validator: (value) =>
              value!.trim().isEmpty ? 'Saisissez une ville.' : null,
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(_busy ? 'Traitement…' : 'Valider'),
        ),
      ],
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/presentation/ui.dart';
import '../data/privacy_repository.dart';

/// Formulaire « Demande sur mes données » (`POST /privacy/data-requests`).
class DataRequestPage extends ConsumerStatefulWidget {
  const DataRequestPage({super.key});

  @override
  ConsumerState<DataRequestPage> createState() => _DataRequestPageState();
}

class _DataRequestPageState extends ConsumerState<DataRequestPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _details = TextEditingController();
  DataRequestType _type = DataRequestType.access;
  Map<String, String> _serverErrors = const {};
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _details]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _clean(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _submit() async {
    setState(() {
      _serverErrors = const {};
      _error = null;
    });
    if (!_form.currentState!.validate()) return;

    setState(() => _sending = true);
    try {
      final reference = await ref
          .read(privacyRepositoryProvider)
          .submitDataRequest(
            type: _type,
            fullName: _name.text.trim(),
            phone: _clean(_phone),
            email: _clean(_email),
            details: _clean(_details),
          );
      if (!mounted) return;
      await _showReference(reference);
      if (mounted) Navigator.of(context).pop();
    } on PrivacyRequestException catch (e) {
      setState(() {
        _serverErrors = e.fields;
        _error = e.message;
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _showReference(String reference) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Demande enregistrée'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Gardez cette référence : elle vous sera demandée pour suivre '
              'votre demande.',
            ),
            const SizedBox(height: 16),
            SelectableText(
              reference,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: reference)),
            child: const Text('Copier'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text("C'est noté"),
          ),
        ],
      ),
    );
  }

  InputDecoration _decoration(String label, String field, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: _serverErrors[field],
      errorMaxLines: 3,
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.border),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String? needContact(String? _) =>
        _clean(_phone) == null && _clean(_email) == null
        ? 'Indiquez un téléphone ou un e-mail.'
        : null;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: DetailTopBar(title: 'Mes données')),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
            sliver: SliverToBoxAdapter(
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Vous pouvez demander à accéder à vos données, à les '
                      'corriger, à les supprimer, à vous opposer à leur '
                      'utilisation ou à les récupérer.',
                      style: TextStyle(color: AppColors.muted, height: 1.45),
                    ),
                    const SizedBox(height: 20),
                    DropdownButtonFormField<DataRequestType>(
                      initialValue: _type,
                      decoration: _decoration('Ma demande', 'type'),
                      items: [
                        for (final type in DataRequestType.values)
                          DropdownMenuItem(
                            value: type,
                            child: Text(type.label),
                          ),
                      ],
                      onChanged: (type) => setState(() => _type = type!),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      decoration: _decoration('Nom complet', 'full_name'),
                      validator: (v) => (v ?? '').trim().isEmpty
                          ? 'Indiquez votre nom.'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: _decoration(
                        'Téléphone',
                        'phone',
                        hint: '+225 07 00 00 00 00',
                      ),
                      validator: needContact,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: _decoration('E-mail', 'email'),
                      validator: needContact,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _details,
                      minLines: 3,
                      maxLines: 6,
                      decoration: _decoration(
                        'Précisions (facultatif)',
                        'details',
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _sending ? null : _submit,
                      child: _sending
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Envoyer ma demande'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

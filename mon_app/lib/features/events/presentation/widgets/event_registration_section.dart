import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/formatting/formatters.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/presentation/ui.dart';
import '../../../membership/presentation/membership_provider.dart';
import '../../../privacy/data/privacy_repository.dart';
import '../../../privacy/presentation/legal_links.dart';
import '../../data/event_repository.dart';
import '../../domain/models/event.dart';
import '../../domain/models/event_registration.dart';

class EventRegistrationSection extends ConsumerStatefulWidget {
  const EventRegistrationSection({
    required this.event,
    required this.routeId,
    super.key,
  });

  final Event event;
  final String routeId;

  @override
  ConsumerState<EventRegistrationSection> createState() =>
      _EventRegistrationSectionState();
}

class _EventRegistrationSectionState extends ConsumerState<EventRegistrationSection> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _church = TextEditingController();
  final _answers = <String, Object>{};
  final _errors = <String, String>{};
  Event? _reloaded;
  bool _editing = false;
  bool _busy = false;
  bool _mustReload = false;
  int _revision = 0;
  String? _message;
  String? _closedStatus;

  /// Case obligatoire, jamais precochee : la demande d'inscription.
  bool _acceptedPolicy = false;

  /// Consentement distinct pour transmettre l'eglise (LEGAL_PUBLIC_APP.md).
  /// Sans lui, ni `church_id` ni `church_name` ne partent.
  bool _churchConsent = false;

  @override
  void dispose() {
    for (final controller in [_name, _phone, _email, _church]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _mustReload || !_acceptedPolicy || !_form.currentState!.validate()) return;
    final event = _reloaded ?? widget.event;
    final registration = event.registration;
    final profile = ref.read(membershipProvider);
    final typed = _church.text.trim();
    final church = _churchConsent ? typed : '';
    final churchId = church.isNotEmpty && church == profile.churchName?.trim()
        ? profile.churchId
        : null;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final message = await ref.read(eventRepositoryProvider).register(event.id, {
        'full_name': _name.text.trim(),
        'phone': _phone.text.trim(),
        if (_email.text.trim().isNotEmpty) 'email': _email.text.trim(),
        'church_id': ?churchId,
        if (church.isNotEmpty) 'church_name': church,
        if (registration.fields.isNotEmpty) ...{
          'registration_form_version': registration.version,
          'answers': _answers,
        },
      });
      if (!mounted) return;
      if (church.isNotEmpty) {
        // Trace du consentement distinct ; un echec ne remet pas en cause
        // l'inscription deja enregistree.
        unawaited(
          ref
              .read(privacyRepositoryProvider)
              .recordConsent(
                ConsentPurpose.eventChurchAssociation,
                granted: true,
                churchId: churchId,
                eventId: event.id,
              )
              .catchError((Object error) => debugPrint('[Privacy] $error')),
        );
      }
      setState(() {
        _editing = false;
        _message = message;
        _reloaded = null;
        _acceptedPolicy = false;
        _churchConsent = false;
      });
      ref.invalidate(eventProvider(widget.routeId));
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.code == 'REGISTRATION_FORM_CHANGED') {
        setState(() => _mustReload = true);
        await _reload();
        return;
      }
      setState(() {
        _errors.addAll(error.fields);
        _message = switch (error.code) {
          'ALREADY_REGISTERED' => 'Vous êtes déjà inscrit à cet événement.',
          'REGISTRATION_CLOSED' => 'Les inscriptions sont clôturées.',
          'EVENT_FULL' => 'Cet événement est complet.',
          _ => error.statusCode == 422
              ? 'Vérifiez les champs indiqués.'
              : error.userMessage,
        };
        if (const {'ALREADY_REGISTERED', 'REGISTRATION_CLOSED', 'EVENT_FULL'}.contains(error.code)) {
          _editing = false;
          _closedStatus = _message;
          _message = null;
        }
      });
      if (_closedStatus != null) ref.invalidate(eventProvider(widget.routeId));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reload() async {
    setState(() => _busy = true);
    try {
      final fresh = await ref.read(eventRepositoryProvider).fetchEvent(
        widget.routeId,
        allowCached: false,
      );
      if (!mounted) return;
      setState(() {
        _reloaded = fresh;
        _editing = fresh.registration.open;
        _mustReload = false;
        _revision++;
        _answers.clear();
        _errors.clear();
        _message = 'Le formulaire a changé. Vérifiez vos réponses avant de renvoyer.';
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _message = error.userMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final registration = (_reloaded ?? widget.event).registration;
    if (!registration.enabled && _message == null && _closedStatus == null) {
      return const SizedBox.shrink();
    }
    final deadline = registration.deadline;
    final remaining = registration.remaining;
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeader('Inscription en ligne'),
            if (deadline != null)
              Text('Date limite · ${FrenchDates.date(deadline)} à ${FrenchDates.time(deadline)}'),
            if (remaining != null)
              Text('$remaining place${remaining == 1 ? '' : 's'} restante${remaining == 1 ? '' : 's'}'),
            if (_closedStatus case final status?)
              Text(status)
            else if (registration.isFromCache)
              TextButton(
                onPressed: () => ref.invalidate(eventProvider(widget.routeId)),
                child: const Text('Vérifier les inscriptions en ligne'),
              )
            else if (registration.full)
              const Text('Événement complet')
            else if (registration.enabled && !registration.open)
              const Text('Inscriptions clôturées')
            else if (registration.open && !_editing)
              FilledButton(
                onPressed: _busy ? null : () => setState(() => _editing = true),
                child: const Text('S’inscrire'),
              ),
            if (_message case final message?)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(message, semanticsLabel: message),
              ),
            if (_editing && !_mustReload && registration.open && !registration.isFromCache)
              _buildForm(registration)
            else if (_mustReload)
              FilledButton(
                onPressed: _busy ? null : _reload,
                child: Text(_busy ? 'Chargement…' : 'Recharger le formulaire'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm(EventRegistration registration) {
    final myChurch = ref.watch(membershipProvider).churchName?.trim();
    final hasChurch = _church.text.trim().isNotEmpty;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _baseField('full_name', 'Nom complet', _name, required: true),
          _baseField('phone', 'Téléphone', _phone, required: true, keyboard: TextInputType.phone),
          _baseField('email', 'E-mail (facultatif)', _email, keyboard: TextInputType.emailAddress),
          _baseField('church_name', 'Église (facultatif)', _church, alternateError: 'church_id'),
          // Jamais prerempli : l'utilisateur choisit d'indiquer son eglise.
          if (!hasChurch && myChurch != null && myChurch.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _busy ? null : () => setState(() => _church.text = myChurch),
                child: Text('Indiquer mon église : $myChurch'),
              ),
            ),
          if (hasChurch)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _churchConsent,
              onChanged: _busy ? null : (value) => setState(() => _churchConsent = value ?? false),
              title: const Text(
                'J’accepte que mon église soit enregistrée avec cette inscription.',
              ),
              subtitle: const Text('Facultatif. Sans cette case, l’église n’est pas transmise.'),
            ),
          for (final field in registration.fields) _customField(field),
          for (final entry in _errors.entries)
            if (!const {'full_name', 'phone', 'email', 'church_name', 'church_id'}.contains(entry.key) &&
                !registration.fields.any((field) => field.id == entry.key || 'answers.${field.id}' == entry.key))
              Text(entry.value),
          const SizedBox(height: 16),
          const Text(
            'Les informations obligatoires sont utilisées uniquement pour gérer votre '
            'inscription à cet événement. L’église et l’adresse e-mail restent '
            'facultatives lorsqu’elles sont indiquées comme telles. Les administrateurs '
            'autorisés de l’événement pourront consulter ces informations. Vous pouvez '
            'exercer vos droits depuis Paramètres > Confidentialité > Exercer mes droits.',
            style: TextStyle(fontSize: 12.5, height: 1.45),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _acceptedPolicy,
            onChanged: _busy ? null : (value) => setState(() => _acceptedPolicy = value ?? false),
            title: const Text(
              'J’ai lu la Politique de confidentialité et je demande mon inscription à cet événement.',
            ),
            subtitle: const PrivacyPolicyLink(),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _busy || !_acceptedPolicy ? null : _submit,
            child: Text(_busy ? 'Envoi…' : 'Envoyer l’inscription'),
          ),
        ],
      ),
    );
  }

  Widget _baseField(
    String id,
    String label,
    TextEditingController controller, {
    bool required = false,
    TextInputType? keyboard,
    String? alternateError,
  }) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      keyboardType: keyboard,
      enabled: !_busy,
      forceErrorText: _errors[id] ?? _errors[alternateError],
      validator: (value) => required && (value == null || value.trim().isEmpty)
          ? 'Champ obligatoire'
          : null,
      onChanged: (_) => setState(() {
        _errors.remove(id);
        _errors.remove(alternateError);
      }),
    ),
  );

  Widget _customField(RegistrationField field) {
    final id = field.id;
    final errorKey = 'answers.$id';
    final error = _errors[errorKey] ?? _errors[id];
    final label = field.required ? '${field.label} *' : field.label;
    void change(Object? value) => setState(() {
      if (value == null || value == '') {
        _answers.remove(id);
      } else {
        _answers[id] = value;
      }
      _errors.remove(errorKey);
      _errors.remove(id);
    });
    String? validate(Object? value) =>
        field.required && (value == null || value == '') ? 'Champ obligatoire' : null;
    final key = ValueKey((id, _revision));
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: switch (field.type) {
        'boolean' => FormField<bool>(
          key: key,
          initialValue: _answers[id] as bool?,
          forceErrorText: error,
          validator: validate,
          builder: (state) => InputDecorator(
            decoration: InputDecoration(labelText: label, errorText: state.errorText),
            child: Wrap(
              spacing: 8,
              children: [
                for (final (value, title) in [(true, 'Oui'), (false, 'Non')])
                  ChoiceChip(
                    label: Text(title),
                    selected: state.value == value,
                    onSelected: _busy ? null : (selected) {
                      final answer = selected ? value : null;
                      state.didChange(answer);
                      change(answer);
                    },
                  ),
              ],
            ),
          ),
        ),
        'select' => DropdownButtonFormField<String>(
          key: key,
          initialValue: _answers[id] as String?,
          decoration: InputDecoration(labelText: label),
          isExpanded: true,
          forceErrorText: error,
          items: [
            for (final option in field.options.toSet())
              DropdownMenuItem(value: option, child: Text(option)),
          ],
          validator: validate,
          onChanged: _busy ? null : change,
        ),
        _ => TextFormField(
          key: key,
          initialValue: _answers[id] as String?,
          enabled: !_busy,
          maxLines: field.type == 'textarea' ? 3 : 1,
          decoration: InputDecoration(labelText: label),
          forceErrorText: error,
          validator: (value) => validate(value?.trim()),
          onChanged: (value) => change(value.trim()),
        ),
      },
    );
  }
}

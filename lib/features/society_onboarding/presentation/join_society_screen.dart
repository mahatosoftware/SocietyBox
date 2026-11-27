import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/features/society_onboarding/data/society_onboarding_repository.dart';

class JoinSocietyScreen extends ConsumerStatefulWidget {
  const JoinSocietyScreen({super.key});

  @override
  ConsumerState<JoinSocietyScreen> createState() => _JoinSocietyScreenState();
}

class _JoinSocietyScreenState extends ConsumerState<JoinSocietyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();
  final _flatCtrl = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _codeCtrl.dispose();
    _flatCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(societyOnboardingRepoProvider).joinSociety(
            joinCode: _codeCtrl.text,
            flatNumber: _flatCtrl.text,
          );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Join Society')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(SbSpacing.xl),
            children: [
              if (_error != null) ...[
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                const SizedBox(height: SbSpacing.md),
              ],
              TextFormField(
                controller: _codeCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Society Join Code',
                  hintText: 'e.g. SB-GREEN-104',
                ),
                validator: (v) =>
                    v != null && v.trim().length >= 4 ? null : 'Enter join code',
              ),
              const SizedBox(height: SbSpacing.md),
              TextFormField(
                controller: _flatCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Flat / Villa Number',
                  hintText: 'e.g. A-402',
                ),
                validator: (v) =>
                    v != null && v.trim().isNotEmpty ? null : 'Required',
              ),
              const SizedBox(height: SbSpacing.xl),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Request Membership'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

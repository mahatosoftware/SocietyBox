import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:societybox/core/configuration/subscription_plan.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/features/society_onboarding/data/society_onboarding_repository.dart';

class RegisterSocietyScreen extends ConsumerStatefulWidget {
  const RegisterSocietyScreen({super.key});

  @override
  ConsumerState<RegisterSocietyScreen> createState() =>
      _RegisterSocietyScreenState();
}

class _RegisterSocietyScreenState extends ConsumerState<RegisterSocietyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _regNoCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _flatsCtrl = TextEditingController(text: '50');
  SubscriptionPlan _plan = SubscriptionPlan.basic;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _regNoCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _pinCtrl.dispose();
    _flatsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(societyOnboardingRepoProvider).registerSociety(
            name: _nameCtrl.text,
            registrationNumber: _regNoCtrl.text,
            address: _addressCtrl.text,
            city: _cityCtrl.text,
            pinCode: _pinCtrl.text,
            totalFlats: int.tryParse(_flatsCtrl.text) ?? 50,
            subscriptionPlan: _plan.id,
          );
      if (mounted) context.go('/onboarding/pending-approval');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register Society')),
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
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Society Name'),
                validator: (v) =>
                    v != null && v.trim().isNotEmpty ? null : 'Required',
              ),
              const SizedBox(height: SbSpacing.md),
              TextFormField(
                controller: _regNoCtrl,
                decoration: const InputDecoration(
                  labelText: 'Registration / Association Number',
                ),
                validator: (v) =>
                    v != null && v.trim().isNotEmpty ? null : 'Required',
              ),
              const SizedBox(height: SbSpacing.md),
              TextFormField(
                controller: _addressCtrl,
                decoration: const InputDecoration(labelText: 'Street Address'),
                validator: (v) =>
                    v != null && v.trim().isNotEmpty ? null : 'Required',
              ),
              const SizedBox(height: SbSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _cityCtrl,
                      decoration: const InputDecoration(labelText: 'City'),
                      validator: (v) =>
                          v != null && v.trim().isNotEmpty ? null : 'Required',
                    ),
                  ),
                  const SizedBox(width: SbSpacing.md),
                  Expanded(
                    child: TextFormField(
                      controller: _pinCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'PIN Code'),
                      validator: (v) =>
                          v != null && v.trim().length >= 5 ? null : 'Invalid',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: SbSpacing.md),
              TextFormField(
                controller: _flatsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Total Flats / Units'),
                validator: (v) =>
                    (int.tryParse(v ?? '') ?? 0) > 0 ? null : 'Enter valid count',
              ),
              const SizedBox(height: SbSpacing.md),
              DropdownButtonFormField<SubscriptionPlan>(
                initialValue: _plan,
                decoration: const InputDecoration(labelText: 'Subscription Tier'),
                items: SubscriptionPlan.values
                    .map(
                      (p) => DropdownMenuItem(value: p, child: Text(p.label)),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _plan = val);
                },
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
                    : const Text('Submit for Approval'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

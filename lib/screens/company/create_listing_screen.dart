import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/format.dart';
import '../../core/validators.dart';
import '../../models/internship.dart';
import '../../providers/auth_provider.dart';
import '../../providers/internship_provider.dart';
import '../../widgets/common.dart';
import '../shared/access_denied.dart';
import 'subscription_screen.dart';

class CreateListingScreen extends StatefulWidget {
  const CreateListingScreen({super.key});

  @override
  State<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends State<CreateListingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _qualifications = TextEditingController();
  final _skills = TextEditingController();
  final _location = TextEditingController();
  final _slots = TextEditingController(text: '1');
  final _hours = TextEditingController(text: '300');
  final Set<String> _programs = {};
  Arrangement _arrangement = Arrangement.onsite;
  String? _industry;
  DateTime? _deadline;
  bool _publishing = false;

  @override
  void initState() {
    super.initState();
    final company = context.read<AuthProvider>().company;
    _location.text = company?.location ?? '';
    _industry = company?.industry;
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _description,
      _qualifications,
      _skills,
      _location,
      _slots,
      _hours,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _showUpgradeDialog(String message) async {
    final upgrade = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.workspace_premium_outlined, size: 40),
        title: const Text('Listing limit reached'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Not now'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('View plans'),
          ),
        ],
      ),
    );
    if (upgrade == true && mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
      );
    }
  }

  Future<void> _publish() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final provider = context.read<InternshipProvider>();
    final company = auth.company;
    if (company == null) return;

    // Free accounts can only keep a few listings active (see subscription).
    final activeCount = provider.companyListings.where((l) => l.isOpen).length;
    if (!company.isPremium && activeCount >= AppConstants.freeListingLimit) {
      await _showUpgradeDialog(
        'Free accounts can keep up to ${AppConstants.freeListingLimit} active '
        'listings. Close a listing or upgrade to Premium to publish more.',
      );
      return;
    }

    setState(() => _publishing = true);
    final skills = _skills.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final error = await provider.create(
      Internship(
        id: '',
        companyId: company.userId,
        companyName: company.companyName,
        title: _title.text.trim(),
        description: _description.text.trim(),
        qualifications: _qualifications.text.trim(),
        preferredPrograms: _programs.toList(),
        skills: skills,
        location: _location.text.trim(),
        industry: _industry ?? company.industry,
        slots: int.parse(_slots.text.trim()),
        hours: int.parse(_hours.text.trim()),
        arrangement: _arrangement,
        deadline: _deadline!,
        postedAt: DateTime.now(),
      ),
    );
    if (!mounted) return;
    setState(() => _publishing = false);

    if (error != null) {
      showSnack(context, error, error: true);
      return;
    }
    Navigator.of(context).pop();
    showSnack(context, 'Listing published. Students can now see it.');
  }

  @override
  Widget build(BuildContext context) {
    // Role-based access control: students cannot post internships.
    if (!context.watch<AuthProvider>().isEmployer) {
      return const AccessDeniedScreen();
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Create listing')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: _title,
                  label: 'Internship title',
                  icon: Icons.work_outline,
                  validator: (v) => Validators.required(v, 'Title'),
                ),
                AppTextField(
                  controller: _description,
                  label: 'Description',
                  icon: Icons.notes_outlined,
                  maxLines: 4,
                  validator: (v) => Validators.required(v, 'Description'),
                ),
                AppTextField(
                  controller: _qualifications,
                  label: 'Qualifications',
                  icon: Icons.verified_outlined,
                  maxLines: 3,
                  validator: (v) => Validators.required(v, 'Qualifications'),
                ),
                AppTextField(
                  controller: _skills,
                  label: 'Required skills',
                  icon: Icons.build_outlined,
                  hint: 'Separate with commas',
                ),
                const Text(
                  'Preferred programs (leave empty for any)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final p in AppConstants.programs)
                      FilterChip(
                        label: Text(p),
                        selected: _programs.contains(p),
                        onSelected: (on) => setState(() {
                          if (on) {
                            _programs.add(p);
                          } else {
                            _programs.remove(p);
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                AppDropdown(
                  label: 'Industry',
                  icon: Icons.category_outlined,
                  value: _industry,
                  items: AppConstants.industries,
                  onChanged: (v) => setState(() => _industry = v),
                ),
                AppTextField(
                  controller: _location,
                  label: 'Internship location',
                  icon: Icons.place_outlined,
                  validator: (v) => Validators.required(v, 'Location'),
                ),
                const Text(
                  'Arrangement',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                SegmentedButton<Arrangement>(
                  segments: [
                    for (final a in Arrangement.values)
                      ButtonSegment(value: a, label: Text(a.label)),
                  ],
                  selected: {_arrangement},
                  onSelectionChanged: (s) => setState(() => _arrangement = s.first),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _slots,
                        label: 'Slots',
                        icon: Icons.people_outline,
                        keyboardType: TextInputType.number,
                        validator: (v) => Validators.positiveInt(v, 'Slots'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppTextField(
                        controller: _hours,
                        label: 'Training hours',
                        icon: Icons.schedule,
                        keyboardType: TextInputType.number,
                        validator: (v) => Validators.positiveInt(v, 'Hours'),
                      ),
                    ),
                  ],
                ),
                FormField<DateTime>(
                  validator: (_) =>
                      _deadline == null ? 'Application deadline is required' : null,
                  builder: (state) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () async {
                        final now = DateTime.now();
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _deadline ?? now.add(const Duration(days: 14)),
                          firstDate: now,
                          lastDate: now.add(const Duration(days: 365)),
                        );
                        if (picked != null) {
                          setState(() => _deadline = picked);
                          state.didChange(picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: fieldDecoration(
                          'Application deadline',
                          icon: Icons.event_outlined,
                        ).copyWith(errorText: state.errorText),
                        child: Text(
                          _deadline == null
                              ? 'Select a date'
                              : formatDate(_deadline!),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                LoadingButton(
                  label: 'Publish Listing',
                  icon: Icons.publish,
                  loading: _publishing,
                  onPressed: _publish,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

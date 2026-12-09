import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/internship_provider.dart';
import '../../widgets/common.dart';

class EditCompanyProfileScreen extends StatefulWidget {
  const EditCompanyProfileScreen({super.key});

  @override
  State<EditCompanyProfileScreen> createState() =>
      _EditCompanyProfileScreenState();
}

class _EditCompanyProfileScreenState extends State<EditCompanyProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _address;
  late final TextEditingController _contact;
  String? _industry;
  String? _city;

  @override
  void initState() {
    super.initState();
    final c = context.read<AuthProvider>().company!;
    _name = TextEditingController(text: c.companyName);
    _description = TextEditingController(text: c.description);
    _address = TextEditingController(text: c.address);
    _contact = TextEditingController(text: c.contactNumber);
    _industry = c.industry;
    _city = c.city;
  }

  @override
  void dispose() {
    for (final c in [_name, _description, _address, _contact]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final internships = context.read<InternshipProvider>();
    final updated = auth.company!.copyWith(
      companyName: _name.text.trim(),
      description: _description.text.trim(),
      industry: _industry,
      city: _city,
      address: _address.text.trim(),
      contactNumber: _contact.text.trim(),
    );
    final error = await auth.saveCompanyProfile(updated);
    if (!mounted) return;
    if (error != null) {
      showSnack(context, error, error: true);
    } else {
      internships.syncCompanyName(updated.userId, updated.companyName);
      Navigator.of(context).pop();
      showSnack(context, 'Company profile updated');
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().busy;
    return Scaffold(
      appBar: AppBar(title: const Text('Edit company profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: _name,
                  label: 'Company name',
                  icon: Icons.business_outlined,
                  validator: (v) => Validators.required(v, 'Company name'),
                ),
                AppTextField(
                  controller: _description,
                  label: 'Business description',
                  icon: Icons.notes_outlined,
                  maxLines: 4,
                  validator: (v) => Validators.required(v, 'Description'),
                ),
                AppDropdown(
                  label: 'Industry',
                  icon: Icons.category_outlined,
                  value: _industry,
                  items: AppConstants.industries,
                  onChanged: (v) => setState(() => _industry = v),
                  validator: (v) => v == null ? 'Industry is required' : null,
                ),
                AppDropdown(
                  label: 'City',
                  icon: Icons.place_outlined,
                  value: _city,
                  items: AppConstants.cities,
                  onChanged: (v) => setState(() => _city = v),
                  validator: (v) => v == null ? 'City is required' : null,
                ),
                AppTextField(
                  controller: _address,
                  label: 'Street / building address (optional)',
                  icon: Icons.location_on_outlined,
                ),
                AppTextField(
                  controller: _contact,
                  label: 'Contact number',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 8),
                LoadingButton(
                  label: 'Save Changes',
                  loading: busy,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

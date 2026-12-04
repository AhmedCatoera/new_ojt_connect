import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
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
  late final TextEditingController _location;
  late final TextEditingController _contact;
  String? _industry;

  @override
  void initState() {
    super.initState();
    final c = context.read<AuthProvider>().company!;
    _name = TextEditingController(text: c.companyName);
    _description = TextEditingController(text: c.description);
    _location = TextEditingController(text: c.location);
    _contact = TextEditingController(text: c.contact);
    _industry = c.industry;
  }

  @override
  void dispose() {
    for (final c in [_name, _description, _location, _contact]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final error = await auth.saveCompanyProfile(
      auth.company!.copyWith(
        companyName: _name.text.trim(),
        description: _description.text.trim(),
        industry: _industry,
        location: _location.text.trim(),
        contact: _contact.text.trim(),
      ),
    );
    if (!mounted) return;
    if (error != null) {
      showSnack(context, error, error: true);
    } else {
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
                AppTextField(
                  controller: _location,
                  label: 'Location',
                  icon: Icons.place_outlined,
                  validator: (v) => Validators.required(v, 'Location'),
                ),
                AppTextField(
                  controller: _contact,
                  label: 'Contact number',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 8),
                LoadingButton(label: 'Save Changes', loading: busy, onPressed: _save),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

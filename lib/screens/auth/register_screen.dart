import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/format.dart';
import '../../core/validators.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  UserRole _role = UserRole.student;
  String? _error;
  bool _hidePassword = true;

  // shared
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  // student (normalized atomic fields)
  final _firstName = TextEditingController();
  final _middleName = TextEditingController();
  final _lastName = TextEditingController();
  String _suffix = '';
  final _university = TextEditingController();
  String? _program;
  int? _yearLevel;

  // employer (normalized atomic fields)
  final _companyName = TextEditingController();
  final _description = TextEditingController();
  String? _city;
  final _address = TextEditingController();
  String? _industry;

  @override
  void dispose() {
    for (final c in [
      _email,
      _password,
      _confirm,
      _firstName,
      _middleName,
      _lastName,
      _university,
      _companyName,
      _description,
      _address,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final navigator = Navigator.of(context);

    final String? error;
    if (_role == UserRole.student) {
      error = await auth.registerStudent(
        firstName: _firstName.text,
        middleName: _middleName.text,
        lastName: _lastName.text,
        suffix: _suffix,
        email: _email.text,
        password: _password.text,
        university: _university.text,
        program: _program!,
        yearLevel: _yearLevel!,
      );
    } else {
      error = await auth.registerCompany(
        companyName: _companyName.text,
        email: _email.text,
        password: _password.text,
        description: _description.text,
        city: _city!,
        address: _address.text,
        industry: _industry!,
      );
    }

    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
    } else {
      // Account created: go back to the root, which now shows the dashboard.
      navigator.popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().busy;
    final isStudent = _role == UserRole.student;
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'I am registering as',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<UserRole>(
                      segments: const [
                        ButtonSegment(
                          value: UserRole.student,
                          label: Text('Student'),
                          icon: Icon(Icons.school_outlined),
                        ),
                        ButtonSegment(
                          value: UserRole.employer,
                          label: Text('Employer'),
                          icon: Icon(Icons.business_outlined),
                        ),
                      ],
                      selected: {_role},
                      onSelectionChanged: (s) => setState(() {
                        _role = s.first;
                        _error = null;
                      }),
                    ),
                    const SizedBox(height: 20),
                    if (_error != null) ErrorBanner(_error!),
                    if (isStudent) ..._studentFields() else ..._employerFields(),
                    AppTextField(
                      controller: _password,
                      label: 'Password',
                      icon: Icons.lock_outline,
                      obscure: _hidePassword,
                      validator: Validators.password,
                      suffix: IconButton(
                        icon: Icon(
                          _hidePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () =>
                            setState(() => _hidePassword = !_hidePassword),
                      ),
                    ),
                    AppTextField(
                      controller: _confirm,
                      label: 'Confirm password',
                      icon: Icons.lock_outline,
                      obscure: _hidePassword,
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Confirm your password';
                        if (v != _password.text) return 'Passwords do not match';
                        return null;
                      },
                    ),
                    const SizedBox(height: 4),
                    LoadingButton(
                      label: 'Register',
                      loading: busy,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _studentFields() => [
        AppTextField(
          controller: _firstName,
          label: 'First name',
          icon: Icons.person_outline,
          validator: (v) => Validators.required(v, 'First name'),
        ),
        AppTextField(
          controller: _middleName,
          label: 'Middle name (optional)',
          icon: Icons.badge_outlined,
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: AppTextField(
                controller: _lastName,
                label: 'Last name',
                icon: Icons.person_outline,
                validator: (v) => Validators.required(v, 'Last name'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppDropdown(
                label: 'Suffix',
                value: _suffix.isEmpty ? 'None' : _suffix,
                items: const ['None', ...AppConstants.nameSuffixes],
                onChanged: (v) =>
                    setState(() => _suffix = (v == null || v == 'None') ? '' : v),
              ),
            ),
          ],
        ),
        AppTextField(
          controller: _email,
          label: 'Email',
          icon: Icons.mail_outline,
          keyboardType: TextInputType.emailAddress,
          validator: Validators.email,
        ),
        AppTextField(
          controller: _university,
          label: 'University or college',
          icon: Icons.school_outlined,
          validator: (v) => Validators.required(v, 'School'),
        ),
        AppDropdown(
          label: 'Course / program',
          icon: Icons.menu_book_outlined,
          value: _program,
          items: AppConstants.programs,
          onChanged: (v) => setState(() => _program = v),
          validator: (v) => v == null ? 'Course is required' : null,
        ),
        AppDropdown(
          label: 'Year level',
          icon: Icons.stairs_outlined,
          value: _yearLevel == null ? null : formatYearLevel(_yearLevel!),
          items: [for (final y in AppConstants.yearLevels) formatYearLevel(y)],
          onChanged: (v) => setState(() {
            _yearLevel = v == null
                ? null
                : AppConstants.yearLevels.firstWhere(
                    (y) => formatYearLevel(y) == v,
                    orElse: () => 1,
                  );
          }),
          validator: (v) => v == null ? 'Year level is required' : null,
        ),
      ];

  List<Widget> _employerFields() => [
        AppTextField(
          controller: _companyName,
          label: 'Company name',
          icon: Icons.business_outlined,
          validator: (v) => Validators.required(v, 'Company name'),
        ),
        AppTextField(
          controller: _email,
          label: 'Company email',
          icon: Icons.mail_outline,
          keyboardType: TextInputType.emailAddress,
          validator: Validators.email,
        ),
        AppTextField(
          controller: _description,
          label: 'Business description',
          icon: Icons.notes_outlined,
          maxLines: 3,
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
      ];
}

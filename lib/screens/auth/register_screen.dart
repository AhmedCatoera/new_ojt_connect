import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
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

  // student
  final _fullName = TextEditingController();
  final _university = TextEditingController();
  String? _course;
  String? _yearLevel;

  // employer
  final _companyName = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController();
  String? _industry;

  @override
  void dispose() {
    for (final c in [
      _email,
      _password,
      _confirm,
      _fullName,
      _university,
      _companyName,
      _description,
      _location,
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
        fullName: _fullName.text,
        email: _email.text,
        password: _password.text,
        university: _university.text,
        course: _course!,
        yearLevel: _yearLevel!,
      );
    } else {
      error = await auth.registerCompany(
        companyName: _companyName.text,
        email: _email.text,
        password: _password.text,
        description: _description.text,
        location: _location.text,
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
          controller: _fullName,
          label: 'Full name',
          icon: Icons.person_outline,
          validator: (v) => Validators.required(v, 'Full name'),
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
          value: _course,
          items: AppConstants.programs,
          onChanged: (v) => setState(() => _course = v),
          validator: (v) => v == null ? 'Course is required' : null,
        ),
        AppDropdown(
          label: 'Year level',
          icon: Icons.stairs_outlined,
          value: _yearLevel,
          items: AppConstants.yearLevels,
          onChanged: (v) => setState(() => _yearLevel = v),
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
        AppTextField(
          controller: _location,
          label: 'Company location',
          icon: Icons.place_outlined,
          validator: (v) => Validators.required(v, 'Location'),
        ),
      ];
}

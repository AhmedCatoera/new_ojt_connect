import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/format.dart';
import '../../core/validators.dart';
import '../../models/resume.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/resume_picker_card.dart';

class EditStudentProfileScreen extends StatefulWidget {
  const EditStudentProfileScreen({super.key});

  @override
  State<EditStudentProfileScreen> createState() =>
      _EditStudentProfileScreenState();
}

class _EditStudentProfileScreenState extends State<EditStudentProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstName;
  late final TextEditingController _middleName;
  late final TextEditingController _lastName;
  late final TextEditingController _contact;
  late final TextEditingController _university;
  late final TextEditingController _skills;
  String _suffix = '';
  String? _program;
  int? _yearLevel;
  String _preferredCity = '';
  Resume? _resume;
  bool _clearedResume = false;
  String? _resumeError;

  @override
  void initState() {
    super.initState();
    final s = context.read<AuthProvider>().student!;
    _firstName = TextEditingController(text: s.firstName);
    _middleName = TextEditingController(text: s.middleName);
    _lastName = TextEditingController(text: s.lastName);
    _suffix = s.suffix;
    _contact = TextEditingController(text: s.contactNumber);
    _university = TextEditingController(text: s.university);
    _skills = TextEditingController(text: s.skills.join(', '));
    _preferredCity = s.preferredCity;
    _program = s.program;
    _yearLevel = s.yearLevel;
    _resume = s.defaultResume;
  }

  @override
  void dispose() {
    for (final c in [
      _firstName,
      _middleName,
      _lastName,
      _contact,
      _university,
      _skills,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final current = auth.student!;
    final skills = normalizeSkills(_skills.text.split(','));

    final updated = current.copyWith(
      firstName: _firstName.text.trim(),
      middleName: _middleName.text.trim(),
      lastName: _lastName.text.trim(),
      suffix: _suffix,
      contactNumber: _contact.text.trim(),
      university: _university.text.trim(),
      program: _program,
      yearLevel: _yearLevel,
      skills: skills,
      preferredCity: _preferredCity,
      defaultResumeId: _resume?.id,
      defaultResume: _resume,
      clearDefaultResume: _clearedResume && _resume == null,
    );

    final error = await auth.saveStudentProfile(updated);
    if (!mounted) return;
    if (error != null) {
      showSnack(context, error, error: true);
    } else {
      Navigator.of(context).pop();
      showSnack(context, 'Profile updated');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final busy = auth.busy;
    final userId = auth.student?.userId ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                        onChanged: (v) => setState(
                          () => _suffix = (v == null || v == 'None') ? '' : v,
                        ),
                      ),
                    ),
                  ],
                ),
                AppTextField(
                  controller: _contact,
                  label: 'Contact number',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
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
                  value:
                      _yearLevel == null ? null : formatYearLevel(_yearLevel!),
                  items: [
                    for (final y in AppConstants.yearLevels) formatYearLevel(y),
                  ],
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
                AppTextField(
                  controller: _skills,
                  label: 'Skills',
                  icon: Icons.build_outlined,
                  hint: 'Separate with commas, e.g. Flutter, SQL, Figma',
                  maxLines: 2,
                ),
                AppDropdown(
                  label: 'Preferred city',
                  icon: Icons.place_outlined,
                  value: _preferredCity.isEmpty ? 'None' : _preferredCity,
                  items: const ['None', ...AppConstants.cities],
                  onChanged: (v) => setState(
                    () => _preferredCity = (v == null || v == 'None') ? '' : v,
                  ),
                ),
                const SectionTitle('Resume'),
                ResumePickerCard(
                  resume: _resume,
                  studentId: userId,
                  errorText: _resumeError,
                  onPicked: (f) => setState(() {
                    _resume = f;
                    _clearedResume = false;
                    _resumeError = null;
                  }),
                  onCleared: () => setState(() {
                    _resume = null;
                    _clearedResume = true;
                    _resumeError = null;
                  }),
                  onError: (m) => setState(() => _resumeError = m),
                ),
                const SizedBox(height: 24),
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

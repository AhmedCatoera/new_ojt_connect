import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/validators.dart';
import '../../models/student_profile.dart';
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
  late final TextEditingController _name;
  late final TextEditingController _contact;
  late final TextEditingController _university;
  late final TextEditingController _skills;
  late final TextEditingController _location;
  String? _course;
  String? _year;
  ResumeFile? _resume;
  String? _resumeError;

  @override
  void initState() {
    super.initState();
    final s = context.read<AuthProvider>().student!;
    _name = TextEditingController(text: s.fullName);
    _contact = TextEditingController(text: s.contact);
    _university = TextEditingController(text: s.university);
    _skills = TextEditingController(text: s.skills.join(', '));
    _location = TextEditingController(text: s.preferredLocation);
    _course = s.course;
    _year = s.yearLevel;
    _resume = s.resume;
  }

  @override
  void dispose() {
    for (final c in [_name, _contact, _university, _skills, _location]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final current = auth.student!;
    final skills = _skills.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final error = await auth.saveStudentProfile(
      current.copyWith(
        fullName: _name.text.trim(),
        contact: _contact.text.trim(),
        university: _university.text.trim(),
        course: _course,
        yearLevel: _year,
        skills: skills,
        preferredLocation: _location.text.trim(),
        resume: _resume,
      ),
    );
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
    final busy = context.watch<AuthProvider>().busy;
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
                  controller: _name,
                  label: 'Full name',
                  icon: Icons.person_outline,
                  validator: (v) => Validators.required(v, 'Full name'),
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
                  value: _course,
                  items: AppConstants.programs,
                  onChanged: (v) => setState(() => _course = v),
                  validator: (v) => v == null ? 'Course is required' : null,
                ),
                AppDropdown(
                  label: 'Year level',
                  icon: Icons.stairs_outlined,
                  value: _year,
                  items: AppConstants.yearLevels,
                  onChanged: (v) => setState(() => _year = v),
                  validator: (v) => v == null ? 'Year level is required' : null,
                ),
                AppTextField(
                  controller: _skills,
                  label: 'Skills',
                  icon: Icons.build_outlined,
                  hint: 'Separate with commas, e.g. Flutter, SQL, Figma',
                  maxLines: 2,
                ),
                AppTextField(
                  controller: _location,
                  label: 'Preferred internship location',
                  icon: Icons.place_outlined,
                ),
                const SectionTitle('Resume'),
                ResumePickerCard(
                  resume: _resume,
                  errorText: _resumeError,
                  onPicked: (f) => setState(() {
                    _resume = f;
                    _resumeError = null;
                  }),
                  onError: (m) => setState(() => _resumeError = m),
                ),
                const SizedBox(height: 24),
                LoadingButton(label: 'Save Changes', loading: busy, onPressed: _save),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

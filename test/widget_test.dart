import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ojt_connect_app/core/format.dart';
import 'package:ojt_connect_app/core/matching.dart';
import 'package:ojt_connect_app/data/mock_repository.dart';
import 'package:ojt_connect_app/main.dart';
import 'package:ojt_connect_app/models/app_user.dart';
import 'package:ojt_connect_app/models/internship.dart';
import 'package:ojt_connect_app/models/student_profile.dart';
import 'package:ojt_connect_app/providers/auth_provider.dart';
import 'package:ojt_connect_app/providers/chat_provider.dart';
import 'package:ojt_connect_app/providers/internship_provider.dart';
import 'package:ojt_connect_app/providers/theme_provider.dart';

void main() {
  testWidgets('App starts on the splash screen then onboarding', (tester) async {
    await tester.pumpWidget(OjtConnectApp(repository: MockRepository()));
    expect(find.text('OJTConnect'), findsOneWidget);

    // Let the splash timer finish.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.text('Discover internships'), findsOneWidget);
  });

  group('Normalized profile & repository behavior', () {
    test('formats atomic student name fields cleanly', () {
      const withAll = StudentProfile(
        userId: 'u1',
        firstName: 'Juan',
        middleName: 'Dela',
        lastName: 'Cruz',
        suffix: 'Jr.',
        email: 'juan@test.com',
        university: 'Test University',
        program: 'BS Computer Science',
        yearLevel: 3,
      );
      expect(withAll.fullName, 'Juan Dela Cruz Jr.');
      expect(withAll.initials, 'JC');
      expect(withAll.yearLevelLabel, '3rd Year');

      const minimal = StudentProfile(
        userId: 'u2',
        firstName: 'Ana',
        lastName: 'Reyes',
        email: 'ana@test.com',
        university: 'Test University',
        program: 'BS Information Technology',
        yearLevel: 1,
      );
      expect(minimal.fullName, 'Ana Reyes');
      expect(minimal.initials, 'AR');
    });

    test('normalizes and deduplicates skills case-insensitively', () {
      expect(
        normalizeSkills([' Flutter ', 'dart', 'FLUTTER', '', 'SQL']),
        ['Flutter', 'dart', 'SQL'],
      );
    });

    test('renaming a company reflects live on its internships', () async {
      final repo = MockRepository();
      final company = await repo.getCompanyProfile('u_company1');
      await repo.saveCompanyProfile(
        company.copyWith(companyName: 'TechNova PH'),
      );

      final listings = await repo.getCompanyInternships('u_company1');
      expect(listings, isNotEmpty);
      expect(listings.every((i) => i.companyName == 'TechNova PH'), isTrue);
    });

    test('registers student with atomic name fields and year level int', () async {
      final repo = MockRepository();
      final user = await repo.registerStudent(
        firstName: 'Jose',
        middleName: 'Protacio',
        lastName: 'Rizal',
        suffix: 'III',
        email: 'jose@test.com',
        password: 'password123',
        university: 'Ateneo',
        program: 'BS Computer Science',
        yearLevel: 4,
      );
      final profile = await repo.getStudentProfile(user.id);
      expect(profile.firstName, 'Jose');
      expect(profile.middleName, 'Protacio');
      expect(profile.lastName, 'Rizal');
      expect(profile.suffix, 'III');
      expect(profile.fullName, 'Jose Protacio Rizal III');
      expect(profile.yearLevel, 4);
      expect(profile.email, 'jose@test.com');
    });
  });

  group('Recommended internship matching', () {
    test('ranks strongly matching internships first for student profile', () async {
      final repo = MockRepository();
      final student = await repo.getStudentProfile('u_student1');
      final provider = InternshipProvider(repo);
      await provider.loadOpen();

      final ranked = provider.filteredFor(student);
      expect(ranked, isNotEmpty);
      // Demo student is BS IT in Quezon City with Flutter & Dart skills,
      // so Mobile App Developer Intern (i1) should rank #1.
      expect(ranked.first.id, 'i1');

      final topMatch = matchInternship(ranked.first, student);
      expect(topMatch.programMatched, isTrue);
      expect(topMatch.cityMatched, isTrue);
      expect(topMatch.matchedSkills, containsAll(['Flutter', 'Dart']));
      expect(topMatch.score, greaterThanOrEqualTo(80));
    });
  });

  group('Listing edit, delete, and forgot password', () {
    test('employer can edit and delete an existing listing', () async {
      final repo = MockRepository();
      final provider = InternshipProvider(repo);
      await provider.loadCompanyListings('u_company1');

      final original = provider.companyListings.firstWhere((i) => i.id == 'i1');
      final edited = Internship(
        id: original.id,
        companyId: original.companyId,
        companyName: original.companyName,
        title: 'Senior Flutter Intern',
        description: original.description,
        qualifications: original.qualifications,
        preferredPrograms: original.preferredPrograms,
        skills: [...original.skills, 'Firebase'],
        city: 'Makati',
        address: 'Ayala Ave.',
        industry: original.industry,
        slots: 5,
        hours: original.hours,
        arrangement: Arrangement.remote,
        deadline: original.deadline.add(const Duration(days: 15)),
        postedAt: original.postedAt,
        active: original.active,
      );

      final updateErr = await provider.update(edited);
      expect(updateErr, isNull);
      final updated = provider.byId('i1');
      expect(updated?.title, 'Senior Flutter Intern');
      expect(updated?.city, 'Makati');
      expect(updated?.slots, 5);

      final deleteErr = await provider.delete('i1');
      expect(deleteErr, isNull);
      expect(provider.byId('i1'), isNull);
    });

    test('forgot password succeeds without error', () async {
      final auth = AuthProvider(MockRepository());
      final error = await auth.sendPasswordResetEmail('student@demo.com');
      expect(error, isNull);
    });

    test('theme provider switches between system, light, and dark modes', () {
      final theme = ThemeProvider();
      expect(theme.mode, ThemeMode.system);
      theme.setMode(ThemeMode.dark);
      expect(theme.mode, ThemeMode.dark);
      theme.setMode(ThemeMode.light);
      expect(theme.mode, ThemeMode.light);
    });
  });

  group('Student-company chat', () {
    test('opens conversation, streams messages, and tracks unread counts', () async {
      final repo = MockRepository();
      final chat = ChatProvider(repo);

      await chat.load('u_student1', UserRole.student);
      expect(chat.conversations, isNotEmpty);
      expect(chat.totalUnreadFor(UserRole.student), 1);

      final existing = chat.conversations.first;
      await chat.markRead(existing.id, UserRole.student);
      expect(chat.totalUnreadFor(UserRole.student), 0);

      // Start a fresh conversation with TechNova Solutions.
      final conv = await chat.openConversation(
        companyId: 'u_company1',
        studentId: 'u_student1',
        internshipId: 'i1',
      );
      expect(conv.companyName, 'TechNova Solutions');
      expect(conv.internshipTitle, 'Mobile App Developer Intern');

      final err = await chat.sendMessage(
        conversationId: conv.id,
        senderId: 'u_student1',
        senderRole: UserRole.student,
        text: 'Hello! Is the Flutter intern slot still open?',
      );
      expect(err, isNull);

      final messages = await chat.watchMessages(conv.id).first;
      expect(messages.length, 1);
      expect(messages.first.text, 'Hello! Is the Flutter intern slot still open?');

      // Employer sees 1 unread message in their inbox.
      final companyConversations =
          await repo.getConversations('u_company1', UserRole.employer);
      final match = companyConversations.firstWhere((c) => c.id == conv.id);
      expect(match.companyUnreadCount, 1);
      expect(match.studentName, 'Maria Clara Santos');
    });
  });
}

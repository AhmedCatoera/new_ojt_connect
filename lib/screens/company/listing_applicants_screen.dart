import 'package:flutter/material.dart';

import '../../models/internship.dart';
import 'applicants_view.dart';

/// Applicants for one listing (opened from Manage Listings).
class ListingApplicantsScreen extends StatelessWidget {
  final Internship internship;

  const ListingApplicantsScreen({super.key, required this.internship});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(internship.title)),
      body: ApplicantsView(listingId: internship.id),
    );
  }
}

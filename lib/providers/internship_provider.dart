import 'package:flutter/foundation.dart';

import '../data/app_repository.dart';
import '../models/internship.dart';

class InternshipProvider extends ChangeNotifier {
  final AppRepository _repo;

  InternshipProvider(this._repo);

  // Student side
  List<Internship> _open = [];
  bool _loading = false;
  String _query = '';
  String? _location;
  String? _program;
  String? _industry;
  Arrangement? _arrangement;

  // Employer side
  List<Internship> _companyListings = [];
  bool _companyLoading = false;

  bool get loading => _loading;
  bool get companyLoading => _companyLoading;
  String get query => _query;
  String? get location => _location;
  String? get program => _program;
  String? get industry => _industry;
  Arrangement? get arrangement => _arrangement;
  List<Internship> get companyListings => _companyListings;

  int get activeFilterCount =>
      [_location, _program, _industry, _arrangement]
          .where((f) => f != null)
          .length;

  /// Open listings narrowed by the search text and every selected filter.
  List<Internship> get filtered {
    final q = _query.trim().toLowerCase();
    return _open.where((i) {
      if (q.isNotEmpty) {
        final haystack = [
          i.title,
          i.companyName,
          i.description,
          i.location,
          i.industry,
          ...i.skills,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      if (_location != null && i.location != _location) return false;
      if (_industry != null && i.industry != _industry) return false;
      if (_arrangement != null && i.arrangement != _arrangement) return false;
      if (_program != null &&
          i.preferredPrograms.isNotEmpty &&
          !i.preferredPrograms.contains(_program)) {
        return false;
      }
      return true;
    }).toList();
  }

  Internship? byId(String id) {
    for (final i in [..._open, ..._companyListings]) {
      if (i.id == id) return i;
    }
    return null;
  }

  Future<void> loadOpen() async {
    _loading = true;
    notifyListeners();
    try {
      _open = await _repo.getOpenInternships();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  void setArrangement(Arrangement? value) {
    _arrangement = value;
    notifyListeners();
  }

  void setFilters({String? location, String? program, String? industry}) {
    _location = location;
    _program = program;
    _industry = industry;
    notifyListeners();
  }

  void clearFilters() {
    _location = null;
    _program = null;
    _industry = null;
    _arrangement = null;
    _query = '';
    notifyListeners();
  }

  // ---- employer ----
  Future<void> loadCompanyListings(String companyId) async {
    _companyLoading = true;
    notifyListeners();
    try {
      _companyListings = await _repo.getCompanyInternships(companyId);
    } finally {
      _companyLoading = false;
      notifyListeners();
    }
  }

  /// Returns an error message, or null on success.
  Future<String?> create(Internship internship) async {
    try {
      final saved = await _repo.createInternship(internship);
      _companyListings = [saved, ..._companyListings];
      notifyListeners();
      return null;
    } on AppException catch (e) {
      return e.message;
    }
  }

  Future<String?> setActive(String internshipId, bool active) async {
    try {
      final updated = await _repo.setInternshipActive(internshipId, active);
      _companyListings = [
        for (final i in _companyListings) i.id == updated.id ? updated : i,
      ];
      notifyListeners();
      return null;
    } on AppException catch (e) {
      return e.message;
    }
  }

  void clear() {
    _open = [];
    _companyListings = [];
    _query = '';
    _location = null;
    _program = null;
    _industry = null;
    _arrangement = null;
    notifyListeners();
  }
}

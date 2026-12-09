import 'package:flutter/foundation.dart';

import '../core/matching.dart';
import '../data/app_repository.dart';
import '../models/internship.dart';
import '../models/student_profile.dart';

enum InternshipSort { recommended, newest }

class InternshipProvider extends ChangeNotifier {
  final AppRepository _repo;

  InternshipProvider(this._repo);

  // Student side
  List<Internship> _open = [];
  bool _loading = false;
  String? _error;
  String _query = '';
  String? _city;
  String? _program;
  String? _industry;
  Arrangement? _arrangement;
  InternshipSort _sort = InternshipSort.recommended;

  // Employer side
  List<Internship> _companyListings = [];
  bool _companyLoading = false;
  String? _companyError;

  bool get loading => _loading;
  String? get error => _error;
  bool get companyLoading => _companyLoading;
  String? get companyError => _companyError;
  String get query => _query;
  String? get city => _city;
  String? get program => _program;
  String? get industry => _industry;
  Arrangement? get arrangement => _arrangement;
  InternshipSort get sort => _sort;
  List<Internship> get companyListings => _companyListings;

  int get activeFilterCount =>
      [_city, _program, _industry, _arrangement]
          .where((f) => f != null)
          .length;

  /// Open listings narrowed by the search text and every selected filter,
  /// ordered either by recommendation score for [student] or by newest first.
  List<Internship> filteredFor(StudentProfile? student) {
    final q = _query.trim().toLowerCase();
    final list = _open.where((i) {
      if (q.isNotEmpty) {
        final haystack = [
          i.title,
          i.companyName,
          i.description,
          i.city,
          i.address,
          i.industry,
          ...i.skills,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      if (_city != null && i.city.toLowerCase() != _city!.toLowerCase()) {
        return false;
      }
      if (_industry != null && i.industry != _industry) return false;
      if (_arrangement != null && i.arrangement != _arrangement) return false;
      if (_program != null &&
          i.preferredPrograms.isNotEmpty &&
          !i.preferredPrograms.contains(_program)) {
        return false;
      }
      return true;
    }).toList();

    if (_sort == InternshipSort.recommended && student != null) {
      final scores = <String, int>{
        for (final i in list) i.id: matchInternship(i, student).score,
      };
      list.sort((a, b) {
        final cmp = (scores[b.id] ?? 0).compareTo(scores[a.id] ?? 0);
        return cmp != 0 ? cmp : b.postedAt.compareTo(a.postedAt);
      });
    } else {
      list.sort((a, b) => b.postedAt.compareTo(a.postedAt));
    }
    return list;
  }

  /// Open listings filtered without student-specific ranking.
  List<Internship> get filtered => filteredFor(null);

  Internship? byId(String id) {
    for (final i in [..._open, ..._companyListings]) {
      if (i.id == id) return i;
    }
    return null;
  }

  Future<void> loadOpen() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _open = await _repo.getOpenInternships();
    } on AppException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Could not load internships. Please try again.';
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

  void setSort(InternshipSort value) {
    if (_sort == value) return;
    _sort = value;
    notifyListeners();
  }

  void setFilters({String? city, String? program, String? industry}) {
    _city = city;
    _program = program;
    _industry = industry;
    notifyListeners();
  }

  void clearFilters() {
    _city = null;
    _program = null;
    _industry = null;
    _arrangement = null;
    _query = '';
    notifyListeners();
  }

  // ---- employer ----
  Future<void> loadCompanyListings(String companyId) async {
    _companyLoading = true;
    _companyError = null;
    notifyListeners();
    try {
      _companyListings = await _repo.getCompanyInternships(companyId);
    } on AppException catch (e) {
      _companyError = e.message;
    } catch (_) {
      _companyError = 'Could not load your listings. Please try again.';
    } finally {
      _companyLoading = false;
      notifyListeners();
    }
  }

  /// Updates the cached display name when an employer renames their company.
  void syncCompanyName(String companyId, String companyName) {
    _companyListings = [
      for (final i in _companyListings)
        i.companyId == companyId ? i.copyWith(companyName: companyName) : i,
    ];
    notifyListeners();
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
    } catch (_) {
      return 'Could not publish listing. Please try again.';
    }
  }

  Future<String?> update(Internship internship) async {
    try {
      final updated = await _repo.updateInternship(internship);
      _companyListings = [
        for (final i in _companyListings) i.id == updated.id ? updated : i,
      ];
      _open = [
        for (final i in _open) i.id == updated.id ? updated : i,
      ];
      notifyListeners();
      return null;
    } on AppException catch (e) {
      return e.message;
    } catch (_) {
      return 'Could not update listing. Please try again.';
    }
  }

  Future<String?> delete(String internshipId) async {
    try {
      await _repo.deleteInternship(internshipId);
      _companyListings =
          _companyListings.where((i) => i.id != internshipId).toList();
      _open = _open.where((i) => i.id != internshipId).toList();
      notifyListeners();
      return null;
    } on AppException catch (e) {
      return e.message;
    } catch (_) {
      return 'Could not delete listing. Please try again.';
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
    } catch (_) {
      return 'Could not update listing status. Please try again.';
    }
  }

  void clear() {
    _open = [];
    _companyListings = [];
    _error = null;
    _companyError = null;
    _query = '';
    _city = null;
    _program = null;
    _industry = null;
    _arrangement = null;
    _sort = InternshipSort.recommended;
    notifyListeners();
  }
}

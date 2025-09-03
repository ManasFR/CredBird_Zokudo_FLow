import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:credbird/repositories/user_repository/kyc_repository.dart';

enum KYCStatus {
  notStarted, // No documents uploaded
  documentsUploaded, // Documents uploaded but pending verification
  verified, // All documents verified
  rejected, // Some documents rejected
  incomplete, // Some documents missing
}

class KYCProvider with ChangeNotifier {
  final _repository = KYCRepository();
  List<dynamic> _allDocuments = [];
  List<dynamic> _pendingDocs = [];
  final Map<String, File?> _selectedFiles = {};
  bool _isLoading = false;
  bool _isSubmitted = false;
  bool _kycDone = false;
  KYCStatus _kycStatus = KYCStatus.notStarted;

  List<dynamic> get allDocuments => _allDocuments;
  List<dynamic> get pendingDocs => _pendingDocs;
  Map<String, File?> get selectedFiles => _selectedFiles;
  bool get isLoading => _isLoading;
  bool get isSubmitted => _isSubmitted;
  bool get isKYCDone => _kycDone;
  KYCStatus get kycStatus => _kycStatus;

  // Document status getters
  bool get hasUploadedDocuments => _allDocuments.any(
    (doc) => doc['status'] == "UPLOADED" || doc['status'] == "VERIFIED",
  );
  bool get hasVerifiedDocuments =>
      _allDocuments.any((doc) => doc['status'] == "VERIFIED");
  bool get hasRejectedDocuments =>
      _allDocuments.any((doc) => doc['status'] == "REJECTED");
  bool get isKYCComplete =>
      _allDocuments.isNotEmpty &&
      _allDocuments.every((doc) => doc['status'] == "VERIFIED");

  List<dynamic> get uploadedDocuments =>
      _allDocuments
          .where(
            (doc) =>
                doc['status'] == "UPLOADED" ||
                doc['status'] == "VERIFIED" ||
                doc['status'] == "REJECTED",
          )
          .toList();

  List<dynamic> get rejectedDocuments =>
      _allDocuments.where((doc) => doc['status'] == "REJECTED").toList();

  Future<void> loadAllDocuments() async {
    _isLoading = true;
    _safeNotifyListeners();
    try {
      _allDocuments = await _repository.getAllDocuments();
      _pendingDocs =
          _allDocuments
              .where(
                (doc) =>
                    doc['status'] == 'PENDING' || doc['status'] == 'REJECTED',
              )
              .toList();
      _updateKYCStatus();

      // Debug logging
      debugPrint('Refreshed - All Documents Count: ${_allDocuments.length}');
      debugPrint('Refreshed - Pending Documents Count: ${_pendingDocs.length}');
      for (var doc in _allDocuments) {
        debugPrint(
          'Refreshed Document: ${doc['documentId']['documentName']} - Status: ${doc['status']} - URLs: ${doc['documentUrl']}',
        );
      }
    } catch (e) {
      debugPrint('Error loading documents: $e');
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  void _updateKYCStatus() {
    if (_allDocuments.isEmpty) {
      _kycStatus = KYCStatus.notStarted;
    } else if (_allDocuments.every((doc) => doc['status'] == "VERIFIED")) {
      _kycStatus = KYCStatus.verified;
    } else if (_allDocuments.any((doc) => doc['status'] == "REJECTED")) {
      _kycStatus = KYCStatus.rejected;
    } else if (_allDocuments.any(
      (doc) =>
        doc['status'] == "UPLOADED" &&
        doc['documentUrl'] != null &&
        doc['documentUrl'] is List &&
        (doc['documentUrl'] as List).isNotEmpty,
    )) {
      _kycStatus = KYCStatus.documentsUploaded;
    } else if (_allDocuments.every(
      (doc) =>
        doc['status'] == "PENDING" &&
        (doc['documentUrl'] == null ||
         !(doc['documentUrl'] is List) ||
         (doc['documentUrl'] as List).isEmpty),
    )) {
      _kycStatus = KYCStatus.notStarted;
    } else {
      _kycStatus = KYCStatus.incomplete;
    }

    debugPrint('Updated KYC Status: $_kycStatus');
    debugPrint(
      'Documents with URLs: ${_allDocuments.where((doc) => doc['documentUrl'] != null && doc['documentUrl'].isNotEmpty).length}',
    );

    // Debug all document statuses
    for (var doc in _allDocuments) {
      debugPrint(
        'Doc: ${doc['documentId']['documentName']} - Status: ${doc['status']} - URLs: ${doc['documentUrl']?.length ?? 0}',
      );
    }
  }

  void selectFile(String docId, File file) {
    _selectedFiles[docId] = file;
    _safeNotifyListeners();
  }

  Future<void> uploadAllDocuments(String registrationId) async {
    _isLoading = true;
    _safeNotifyListeners();

    try {
      debugPrint('Uploading documents for registration ID: $registrationId');
      debugPrint('Pending docs count: ${_pendingDocs.length}');

      for (var doc in _pendingDocs) {
        final docId = doc['documentId']['_id'];
        final file = _selectedFiles[docId];
        debugPrint(
          'Processing doc: ${doc['documentId']['documentName']}, File selected: ${file != null}',
        );

        if (file != null) {
          await _repository.uploadDocument(registrationId, docId, file);
        }
      }
      _isSubmitted = true;

      // Wait a bit before refreshing to allow backend processing
      await Future.delayed(const Duration(seconds: 2));
      await loadAllDocuments(); // Refresh the documents list
    } catch (e) {
      debugPrint('Error uploading documents: $e');
      rethrow;
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  Future<void> checkKYCStatus() async {
    _isLoading = true;
    _safeNotifyListeners();

    try {
      _kycDone = await _repository.checkKYCStatus();
      if (!_kycDone) {
        await loadAllDocuments();
      }
    } catch (e) {
      debugPrint('Error checking KYC status: $e');
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  // Safe way to call notifyListeners that avoids calling during build
  void _safeNotifyListeners() {
    if (SchedulerBinding.instance.schedulerPhase !=
        SchedulerPhase.persistentCallbacks) {
      notifyListeners();
    } else {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        notifyListeners();
      });
    }
  }

  // Method to initialize KYC status without immediately notifying listeners
  Future<void> initializeKYCStatus() async {
    try {
      _kycDone = await _repository.checkKYCStatus();
      _allDocuments = await _repository.getAllDocuments();
      _pendingDocs =
          _allDocuments
              .where(
                (doc) =>
                    doc['status'] == 'PENDING' || doc['status'] == 'REJECTED',
              )
              .toList();
      _updateKYCStatus();

      // Debug logging to understand the data structure
      debugPrint('KYC Status: $_kycDone');
      debugPrint('All Documents Count: ${_allDocuments.length}');
      debugPrint('Pending Documents Count: ${_pendingDocs.length}');

      // Don't call notifyListeners here - let the UI handle it
    } catch (e) {
      debugPrint('Error initializing KYC status: $e');
    }
  }
}

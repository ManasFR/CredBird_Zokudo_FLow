// ignore_for_file: use_build_context_synchronously

import 'dart:io';
import 'package:credbird/view/initial_views/landing_page_view.dart';
import 'package:credbird/viewmodel/authentication_provider.dart';
import 'package:credbird/viewmodel/profile_providers/kyc_provider.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:credbird/viewmodel/theme_provider.dart';
import 'package:lottie/lottie.dart';

class KYCView extends StatefulWidget {
  const KYCView({super.key});

  @override
  State<KYCView> createState() => _KYCViewState();
}

class _KYCViewState extends State<KYCView> {
  String? registrationId;
  bool isSubmitted = false;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeView();
  }

  Future<void> _initializeView() async {
    final authViewModel = Provider.of<AuthViewModel>(context, listen: false);
    final kycProvider = Provider.of<KYCProvider>(context, listen: false);

    // Fetch user details (which now includes registration ID extraction)
    await authViewModel.fetchUserDetails();

    // Load registration ID after user details are fetched
    await _loadRegistrationId();

    // Initialize KYC status without triggering immediate UI updates
    await kycProvider.initializeKYCStatus();

    // Now update the UI safely
    if (mounted) {
      setState(() {
        _isInitialized = true;
      });
    }
  }

  Future<void> _loadRegistrationId({String? forcedRegistrationId}) async {
    final authViewModel = Provider.of<AuthViewModel>(context, listen: false);
    final regId = authViewModel.registrationId;
    debugPrint('[KYCView] Final registration ID: ${regId ?? 'null'}');
    debugPrint('[KYCView] User ID: ${authViewModel.userId ?? 'null'}');
    
    if (regId == null) {
      debugPrint('[KYCView] Warning: Registration ID is null, checking SharedPreferences...');
      final prefs = await SharedPreferences.getInstance();
      final storedRegId = prefs.getString('registrationId');
      debugPrint('[KYCView] Registration ID from SharedPreferences: ${storedRegId ?? 'null'}');
      
      if (storedRegId != null) {
        authViewModel.registrationId = storedRegId;
        if (mounted) {
          setState(() {
            registrationId = storedRegId;
          });
        }
        return;
      }
    }
    
    if (mounted) {
      setState(() {
        registrationId = regId;
      });
    }
  }

  Future<void> _pickFile(String documentId) async {
    if (isSubmitted) return;

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'png'],
      );

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        if (mounted) {
          Provider.of<KYCProvider>(
            context,
            listen: false,
          ).selectFile(documentId, file);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking file: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _submitDocuments() async {
    debugPrint('[_submitDocuments] registrationId at submit: ' + (registrationId ?? 'null'));
    if (registrationId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Registration ID not found')));
      return;
    }

    // Validate that files are selected for all pending documents
    final kycProvider = Provider.of<KYCProvider>(context, listen: false);
    bool hasSelectedFiles = true;
    for (var doc in kycProvider.pendingDocs) {
      final docId = doc['documentId']['_id'];
      if (kycProvider.selectedFiles[docId] == null) {
        hasSelectedFiles = false;
        break;
      }
    }

    if (!hasSelectedFiles) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please select files for all required documents'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      isSubmitted = true;
    });

    try {
      debugPrint('Submitting documents for registration ID: $registrationId');

      await Provider.of<KYCProvider>(
        context,
        listen: false,
      ).uploadAllDocuments(registrationId!);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Documents uploaded successfully'),
            backgroundColor: Colors.green,
          ),
        );

        // Wait a bit longer to allow backend processing
        await Future.delayed(const Duration(seconds: 3));

        // Force refresh the documents
        if (mounted) {
          await Provider.of<KYCProvider>(
            context,
            listen: false,
          ).loadAllDocuments();
        }

        // Navigate back or to next screen
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const LandingPageView()),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isSubmitted = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error uploading documents: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (!_isInitialized) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          title: Text(
            'KYC Verification',
            style: TextStyle(
              color: theme.primaryColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          iconTheme: IconThemeData(color: theme.primaryColor),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Consumer<KYCProvider>(
      builder: (context, kycProvider, child) {
        if (kycProvider.isLoading) {
          return Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              title: Text(
                'KYC Verification',
                style: TextStyle(
                  color: theme.primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              iconTheme: IconThemeData(color: theme.primaryColor),
            ),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            title: Text(
              'KYC Verification',
              style: TextStyle(
                color: theme.primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            iconTheme: IconThemeData(color: theme.primaryColor),
          ),
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildKYCStatusCard(kycProvider, theme),
                  SizedBox(height: 24),
                  _buildDocumentsList(kycProvider, theme),
                  SizedBox(height: 24),
                  
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildKYCStatusCard(KYCProvider kycProvider, ThemeData theme) {
    switch (kycProvider.kycStatus) {
      case KYCStatus.verified:
        return _buildStatusCard(
          title: 'KYC Verification Complete',
          subtitle: 'All your documents have been verified successfully.',
          icon: Icons.check_circle,
          color: Colors.green,
          theme: theme,
        );

      case KYCStatus.documentsUploaded:
        return _buildStatusCard(
          title: 'Documents Under Review',
          subtitle:
              'Your documents have been uploaded and are being verified. This process may take some time.',
          icon: Icons.pending_outlined,
          color: Colors.blue,
          theme: theme,
        );

      case KYCStatus.rejected:
        return _buildStatusCard(
          title: 'Document Review Required',
          subtitle:
              'Some of your documents need to be re-uploaded. Please check the rejected documents below.',
          icon: Icons.error_outline,
          color: Colors.red,
          theme: theme,
        );

      case KYCStatus.incomplete:
      case KYCStatus.notStarted:
      default:
        return _buildStatusCard(
          title: 'KYC Documents Required',
          subtitle:
              'Please upload the required documents to complete your KYC verification.',
          icon: Icons.upload_file,
          color: Colors.orange,
          theme: theme,
        );
    }
  }

  Widget _buildStatusCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required ThemeData theme,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade700, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentsList(KYCProvider kycProvider, ThemeData theme) {
    if (kycProvider.kycStatus == KYCStatus.verified) {
      return _buildUploadedDocumentsList(kycProvider, theme);
    } else if (kycProvider.kycStatus == KYCStatus.documentsUploaded) {
      return _buildUploadedDocumentsList(kycProvider, theme);
    } else if (kycProvider.kycStatus == KYCStatus.rejected) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildUploadedDocumentsList(kycProvider, theme),
          SizedBox(height: 24),
          if (kycProvider.pendingDocs.isNotEmpty)
            _buildPendingDocumentsList(kycProvider, theme),
        ],
      );
    } else {
      return _buildPendingDocumentsList(kycProvider, theme);
    }
  }

  Widget _buildUploadedDocumentsList(KYCProvider kycProvider, ThemeData theme) {
    final uploadedDocs = kycProvider.uploadedDocuments;

    if (uploadedDocs.isEmpty) return SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Document Status',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: theme.primaryColor,
          ),
        ),
        SizedBox(height: 16),
        ...uploadedDocs.map((doc) {
          final status = doc['status'];
          Color statusColor;
          IconData statusIcon;

          switch (status) {
            case 'VERIFIED':
              statusColor = Colors.green;
              statusIcon = Icons.check_circle;
              break;
            case 'REJECTED':
              statusColor = Colors.red;
              statusIcon = Icons.cancel;
              break;
            case 'UPLOADED':
            default:
              statusColor = Colors.orange;
              statusIcon = Icons.pending;
              break;
          }

          return Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Colors.grey.shade200, width: 1),
            ),
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              title: Text(
                doc['documentId']['documentName'],
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 8),
                  Text('Status: $status', style: TextStyle(color: statusColor)),
                  if (status == 'REJECTED' &&
                      doc['rejectionReason']?.isNotEmpty == true)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Reason: ${doc['rejectionReason']}',
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
              trailing: Icon(statusIcon, color: statusColor, size: 28),
            ),
          );
        }).toList(),
      ],
    );
  }

  Widget _buildPendingDocumentsList(KYCProvider kycProvider, ThemeData theme) {
    if (kycProvider.pendingDocs.isEmpty) return SizedBox();

    final isReupload = kycProvider.kycStatus == KYCStatus.rejected;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isReupload ? 'Re-upload Required Documents' : 'Required Documents',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: theme.primaryColor,
          ),
        ),
        SizedBox(height: 8),
        Text(
          isReupload
              ? 'Please re-upload the following documents:'
              : 'Please upload the following documents to complete your KYC verification:',
          style: TextStyle(color: Colors.grey.shade600, height: 1.5),
        ),
        SizedBox(height: 16),
        ...kycProvider.pendingDocs.map((doc) {
          final documentId = doc['documentId']['_id'];
          final docName = doc['documentId']['documentName'];
          final selectedFile = kycProvider.selectedFiles[documentId];
          final isRejected = doc['status'] == 'REJECTED';

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isRejected ? Colors.red.shade50 : theme.cardColor,
              borderRadius: BorderRadius.circular(12),
              border:
                  isRejected
                      ? Border.all(color: Colors.red.shade200, width: 1)
                      : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        docName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (isRejected)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'REJECTED',
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                if (isRejected &&
                    doc['rejectionReason']?.isNotEmpty == true) ...[
                  SizedBox(height: 8),
                  Text(
                    'Rejection Reason: ${doc['rejectionReason']}',
                    style: TextStyle(
                      color: Colors.red.shade700,
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        selectedFile?.path.split('/').last ??
                            "No file selected",
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    TextButton(
                      onPressed:
                          isSubmitted ? null : () => _pickFile(documentId),
                      child: Text(
                        "Choose File",
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isSubmitted ? Colors.grey : theme.primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }).toList(),

        // Submit button
        if (kycProvider.pendingDocs.isNotEmpty && !isSubmitted)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 16),
            child: ElevatedButton(
              onPressed: _submitDocuments,
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                isReupload ? 'Re-submit Documents' : 'Submit Documents',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildKYCCompletedScreen(Map<String, dynamic> theme) {
    return Scaffold(
      backgroundColor: theme["scaffoldBackground"],
      appBar: AppBar(
        title: Text("KYC Verification"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: theme["textColor"],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset(
              'assets/animation.json',
              width: 200,
              height: 200,
              repeat: false,
            ),
            SizedBox(height: 20),
            Text(
              "KYC Verification Complete",
              style: TextStyle(
                color: theme["textColor"],
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: theme["textColor"],
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 12,
                ),
              ),
              child: Text(
                "Continue",
                style: TextStyle(color: theme["backgroundColor"]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKYCInProgressScreen(Map<String, dynamic> theme) {
    return Scaffold(
      backgroundColor: theme["scaffoldBackground"],
      appBar: AppBar(
        title: Text("KYC Verification"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: theme["textColor"],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset(
              'assets/processing.json',
              width: 200,
              height: 200,
              repeat: true,
            ),
            SizedBox(height: 20),
            Text(
              "KYC Verification In Progress",
              style: TextStyle(
                color: theme["textColor"],
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 10),
            Text(
              "Please wait while we validate your documents.",
              style: TextStyle(color: theme["secondaryText"], fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

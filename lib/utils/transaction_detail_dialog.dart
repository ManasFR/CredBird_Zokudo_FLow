
import 'package:credbird/model/user_models/api_transaction_model.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:credbird/repositories/remitence_repository/document_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void showTransactionDetailDialog(BuildContext context, ApiTransaction transaction, {Map<String, dynamic>? transactionDetail}) {
  final dateFormat = DateFormat('MMM dd, yyyy - hh:mm a');
  final currencyFormat = NumberFormat.currency(symbol: transaction.currency);

  // Find SWIFT and Receipt document URLs if available
  String? swiftUrl;
  String? receiptUrl;
  String? invoiceUrl;
  print('🔍 Looking for SWIFT and Receipt documents in transaction details...');
  if (transactionDetail != null && transactionDetail['invoices'] is List) {
    final invoices = transactionDetail['invoices'] as List;
    print('📄 Found ${invoices.length} invoices');
    for (var invoice in invoices) {
      final docs = invoice['document'] as List<dynamic>? ?? [];
      print('📋 Found ${docs.length} documents in invoice');
      for (var doc in docs) {
        final docName = doc['documentId']?['documentName']?.toString()?.toLowerCase() ?? '';
        final urls = _extractDocumentUrls(doc);
        print('📄 Document: $docName, URLs: ${urls.length}');
        if (docName.contains('swift') && urls.isNotEmpty) {
          swiftUrl = urls.first;
          print('✅ Found SWIFT document: $swiftUrl');
        }
        if (docName.contains('receipt') && urls.isNotEmpty) {
          receiptUrl = urls.first;
          print('✅ Found Receipt document: $receiptUrl');
        }
        if (docName.contains('invoice') && urls.isNotEmpty) {
          invoiceUrl = urls.first;
          print('✅ Found Invoice document: $invoiceUrl');
        }
      }
    }
  }

  // Show the dialog first
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Transaction Details'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('Transaction ID', transaction.transactionId),
            _buildDetailRow('Reference No', transaction.referenceNo),
            _buildDetailRow('Date', dateFormat.format(transaction.createdAt)),
            _buildDetailRow('Status', transaction.status),
            _buildDetailRow('Remittance Type', transaction.remittanceType),
            SizedBox(height: 16),
            Text('Sender Details', style: TextStyle(fontWeight: FontWeight.bold)),
            _buildDetailRow('Name', transaction.remitterName),
            _buildDetailRow('Email', transaction.remitterEmail),
            _buildDetailRow('Phone', transaction.remitterPhone),
            SizedBox(height: 16),
            Text('Beneficiary Details', style: TextStyle(fontWeight: FontWeight.bold)),
            _buildDetailRow('Name', transaction.beneficiaryName),
            SizedBox(height: 16),
            Text('Amount Details', style: TextStyle(fontWeight: FontWeight.bold)),
            _buildDetailRow('Net Amount', currencyFormat.format(transaction.netAmount)),
            if (transaction.invoiceAmount != null)
              _buildDetailRow('Invoice Amount', currencyFormat.format(transaction.invoiceAmount!)),
            if (transaction.additionalDetails != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 16),
                  Text('Additional Details', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text(transaction.additionalDetails!),
                ],
              ),
          ],
        ),
      ),
      actions: [
        if (transaction.status.toLowerCase() == 'completed') ...[
          TextButton(
            onPressed: swiftUrl != null ? () async {
              await _launchUrl(context, swiftUrl!);
            } : null,
            child: Text(
              swiftUrl != null 
                ? 'Download SWIFT Copy' 
                : 'SWIFT Copy (Not Available Yet)',
              style: TextStyle(
                color: swiftUrl != null ? null : Colors.grey,
              ),
            ),
          ),
          TextButton(
            onPressed: receiptUrl != null ? () async {
              await _launchUrl(context, receiptUrl!);
            } : null,
            child: Text(
              receiptUrl != null 
                ? 'Download Receipt' 
                : 'Receipt (Not Available Yet)',
              style: TextStyle(
                color: receiptUrl != null ? null : Colors.grey,
              ),
            ),
          ),
          TextButton(
            onPressed: invoiceUrl != null ? () async {
              await _launchUrl(context, invoiceUrl!);
            } : null,
            child: Text(
              invoiceUrl != null 
                ? 'Download Invoice' 
                : 'Invoice (Not Available Yet)',
              style: TextStyle(
                color: invoiceUrl != null ? null : Colors.grey,
              ),
            ),
          ),
          if (swiftUrl == null || receiptUrl == null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                'Documents will be available once the transaction is fully processed.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
                textAlign: TextAlign.center,
              ),
            ),
        ],
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Close'),
        ),
      ],
    ),
  );

  // After showing the dialog, fetch missing documents asynchronously
  if (swiftUrl == null || receiptUrl == null || invoiceUrl == null) {
    _fetchMissingDocumentsAfterDialog(context, transaction.id);
  }
}

// New async function to fetch missing documents after dialog is shown
Future<void> _fetchMissingDocumentsAfterDialog(BuildContext context, String transactionId) async {
  try {
    final docs = await _fetchTransactionDocuments(transactionId);
    String? swiftUrl;
    String? receiptUrl;
    String? invoiceUrl;
    for (var doc in docs) {
      final docName = doc['documentId']?['documentName']?.toString()?.toLowerCase() ?? '';
      final urls = _extractDocumentUrls(doc);
      if (docName.contains('swift') && urls.isNotEmpty && swiftUrl == null) {
        swiftUrl = await _getPublicUrlIfNeeded(urls.first);
      }
      if (docName.contains('receipt') && urls.isNotEmpty && receiptUrl == null) {
        receiptUrl = await _getPublicUrlIfNeeded(urls.first);
      }
      if (docName.contains('invoice') && urls.isNotEmpty && invoiceUrl == null) {
        invoiceUrl = await _getPublicUrlIfNeeded(urls.first);
      }
    }
    // Optionally, you can update the UI here (e.g., using a callback or state management)
    print('Fetched after dialog: SWIFT: $swiftUrl, Receipt: $receiptUrl, Invoice: $invoiceUrl');
  } catch (e) {
    print('Error fetching transaction documents: $e');
  }
}

Future<void> _launchUrl(BuildContext context, String url) async {
  try {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Downloading file...')),
    );
    
    // Handle different URL types
    if (url.startsWith('data:')) {
      // Handle base64 encoded data
      await _handleBase64Url(context, url);
    } else {
      // Handle regular HTTP URLs
      await _handleHttpUrl(context, url);
    }
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error downloading file: $e')),
    );
  }
}

Future<void> _handleHttpUrl(BuildContext context, String url) async {
  // Convert to public URL if needed
  final publicUrl = await _getPublicUrlIfNeeded(url);
  print('Attempting to download: $publicUrl');
  final response = await http.get(
    Uri.parse(publicUrl),
    headers: {
      'Content-Type': 'application/json',
      // Add any required headers for authentication if needed
      // 'Authorization': 'Bearer $token',
    },
  );
  print('Download response status: ${response.statusCode}');
  if (response.statusCode == 200) {
    // Get the documents directory
    final directory = await getApplicationDocumentsDirectory();
    final fileName = publicUrl.split('/').last.split('?').first;
    final filePath = '${directory.path}/$fileName';
    final file = File(filePath);
    
    // Write the file
    await file.writeAsBytes(response.bodyBytes);
    
    // Open the file
    final result = await OpenFile.open(filePath);
    if (result.type != ResultType.done) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No PDF app found. Please install a PDF viewer to open this file.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('File downloaded and opened: $fileName')),
      );
    }
  } else {
    print('Download failed. Response body: ${response.body}');
    throw Exception('Failed to download file: ${response.statusCode}');
  }
}

Future<void> _handleBase64Url(BuildContext context, String url) async {
  try {
    // Extract base64 data from data URL
    final base64Data = url.split(',')[1];
    final bytes = base64Decode(base64Data);
    
    // Get the documents directory
    final directory = await getApplicationDocumentsDirectory();
    final fileName = 'document_${DateTime.now().millisecondsSinceEpoch}.pdf';
    final filePath = '${directory.path}/$fileName';
    final file = File(filePath);
    
    // Write the file
    await file.writeAsBytes(bytes);
    
    // Open the file
    final result = await OpenFile.open(filePath);
    if (result.type != ResultType.done) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No PDF app found. Please install a PDF viewer to open this file.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('File downloaded and opened: $fileName')),
      );
    }
  } catch (e) {
    throw Exception('Failed to process base64 file: $e');
  }
}

Future<void> _fetchMissingDocuments(BuildContext context, String transactionId, String? swiftUrl, String? receiptUrl) async {
  print('🔄 Attempting to fetch missing documents for transaction ID: $transactionId');
  try {
    // For now, we'll skip this API call since we don't have the proper endpoint
    // This can be implemented later when the API endpoint is available
    print('⚠️ API endpoint for fetching documents not implemented yet');
    return;
    
    // Example implementation when API is available:
    // final response = await http.get(
    //   Uri.parse('$baseUrl$apiPrefix/p-access/transaction-documents/$transactionId'),
    //   headers: {
    //     'Content-Type': 'application/json',
    //     'p-key': p_key,
    //     'Authorization': 'Bearer $token',
    //   },
    // );
  } catch (e) {
    print('❌ Error fetching documents from API: $e');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error fetching documents from API: $e')),
    );
  }
}

  Future<List<dynamic>> _fetchTransactionDocuments(String transactionId) async {
    try {
      // Use the existing DocumentRepository to fetch transaction documents
      final documentRepo = DocumentRepository();
      final response = await documentRepo.getTransactionDocumentsByStatus(transactionId: transactionId);
      
      print('API response for transaction documents: $response');
      
      // Extract documents from the response
      List<dynamic> allDocs = [];
      
      // Check if response is a List (the data array from API)
      if (response is List) {
        for (var docGroup in response) {
          if (docGroup is Map && docGroup['docs'] is List) {
            allDocs.addAll(docGroup['docs'] as List);
          } else if (docGroup is Map && docGroup['docs'] != null) {
            print('⚠️ docGroup["docs"] is not a List:  [33m${docGroup['docs'].runtimeType} [0m - ${docGroup['docs']}');
          }
        }
      } else {
        print('⚠️ Unexpected response structure:  [33m${response.runtimeType} [0m');
      }
      
      print('📄 Fetched ${allDocs.length} documents from API');
      return allDocs;
    } catch (e) {
    print('❌ Error fetching transaction documents: $e');
    return [];
  }
}

Future<String> _getPublicUrlIfNeeded(String url) async {
  if (url.contains('amazonaws.com') && !url.contains('?')) {
    // Private S3 URL, get public link
    final apiDomain = dotenv.env['API_DOMAIN'] ?? '';
    final apiPrefix = dotenv.env['API_PREFIX'] ?? '';
    final pKey = dotenv.env['P_KEY'] ?? '';
    final prefs = await SharedPreferences.getInstance();
    
    // First check for temporary token (used during registration)
    final tempToken = prefs.getString('tempToken');
    final token = tempToken ?? prefs.getString('token');
    
    final apiUrl = Uri.parse('$apiDomain$apiPrefix/p-access/common/createPublic');
    final response = await http.post(apiUrl,
      headers: {
        'p-key': pKey,
        if (token != null) 'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'fileUri': url}),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['data'] is String ? data['data'] : url;
    }
  }
  return url;
}

// Helper to safely extract a list of URLs from doc['documentUrl']
List<String> _extractDocumentUrls(dynamic doc) {
  final urlField = doc['documentUrl'];
  if (urlField is List) {
    return urlField.whereType<String>().toList();
  } else if (urlField is String && urlField.isNotEmpty) {
    return [urlField];
  } else {
    return [];
  }
}

Widget _buildDetailRow(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            '$label:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(value),
        ),
      ],
    ),
  );
}
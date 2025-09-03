import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:oauth1/oauth1.dart' as oauth1;

class BlockTicketScreen extends StatefulWidget {
  final String tripId;
  final List<String> selectedSeats;
  final String doj;
  final int? bpId;
  final int? dpId;
  final int? sourceId;
  final int? destId;
  final Map<String, Map<String, dynamic>>? seatData; // Seat layout data

  BlockTicketScreen({
    required this.tripId,
    required this.selectedSeats,
    required this.doj,
    this.bpId,
    this.dpId,
    this.sourceId,
    this.destId,
    this.seatData,
  });

  @override
  _BlockTicketScreenState createState() => _BlockTicketScreenState();
}

class _BlockTicketScreenState extends State<BlockTicketScreen> {
  String passengerContact = '';
  String blockId = '';
  bool isLoading = false;
  String error = '';
  List<Map<String, dynamic>> passengers = [];

  @override
  void initState() {
    super.initState();
    passengers = List.generate(widget.selectedSeats.length, (index) => {
      'name': '', 'age': 0, 'gender': 'MALE', 'title': 'Mr', 'email': '',
      'idType': 'AADHAR', 'idNumber': '', 'mobile': '', 'address': '', 'primary': index == 0 ? 'true' : 'false'
    });
  }

  Future<void> blockTicket() async {
    if (widget.bpId == null || widget.dpId == null || widget.sourceId == null || widget.destId == null) {
      setState(() {
        error = 'Missing boarding, dropping, source, or destination points';
      });
      return;
    }

    // Validate passenger data after form fill
    for (int i = 0; i < passengers.length; i++) {
      final pass = passengers[i];
      if (pass['name'].toString().trim().isEmpty ||
          pass['age'] == 0 ||
          pass['mobile'].toString().trim().isEmpty ||
          pass['idNumber'].toString().trim().isEmpty) {
        setState(() {
          error = 'Please fill all required fields for seat ${widget.selectedSeats[i]}';
        });
        return;
      }
    }

    setState(() {
      isLoading = true;
      error = '';
    });

    final consumerKey = dotenv.env['CONSUMER_KEY'] ?? '';
    final consumerSecret = dotenv.env['CONSUMER_SECRET'] ?? '';

    final platform = oauth1.Platform(
      'https://api.seatseller.travel/oauth/request_token',
      'https://api.seatseller.travel/oauth/authorize',
      'https://api.seatseller.travel/oauth/access_token',
      oauth1.SignatureMethods.hmacSha1
    );
    final clientCredentials = oauth1.ClientCredentials(consumerKey, consumerSecret);
    final client = oauth1.Client(platform.signatureMethod, clientCredentials, null);

    try {
      final body = {
        'availableTripID': int.parse(widget.tripId),
        'boardingPointId': widget.bpId,
        'droppingPointId': widget.dpId,
        'source': widget.sourceId,
        'destination': widget.destId,
        'doj': widget.doj,
        'passengerContact': passengers[0]['mobile'],
        'inventoryItems': widget.selectedSeats.map((seat) {
          final index = widget.selectedSeats.indexOf(seat);
          final pass = passengers[index];
          final seatData = widget.seatData?[seat] ?? {'fare': 1000.0, 'ladiesSeat': 'false'};
          return {
            'seatname': seat,
            'fare': seatData['fare'],
            'ladiesSeat': seatData['ladiesSeat'].toString(),
            'passenger': [{
              'name': pass['name'].toString().trim(),
              'age': pass['age'].toString(),
              'gender': pass['gender'].toString().toUpperCase(),
              'title': pass['title'].toString(),
              'email': pass['email'].toString().trim(),
              'idType': pass['idType'].toString().toUpperCase(),
              'idNumber': pass['idNumber'].toString().trim(),
              'mobile': pass['mobile'].toString().trim(),
              'address': pass['address'].toString().trim(),
              'primary': pass['primary'].toString()
            }]
          };
        }).toList(),
      };

      print("📦 Request Body: ${JsonEncoder.withIndent('  ').convert(body)}");

      final response = await client.post(
        Uri.parse('http://api.seatseller.travel/blockticket'),
        body: json.encode(body),
        headers: {'Content-Type': 'application/json'},
      );

      print("📡 Response Status: ${response.statusCode}");
      print("📦 Response Body: ${response.body}");

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          blockId = data['blockId']?.toString() ?? data['blockKey']?.toString() ?? '';
          isLoading = false;
        });
        if (blockId.isEmpty) {
          setState(() {
            error = 'Block ID not received in response: ${response.body}';
          });
        }
      } else if (response.statusCode == 403) {
        setState(() {
          error = 'Authentication failed. Please check your API credentials or wallet balance.';
          isLoading = false;
        });
      } else {
        setState(() {
          error = 'Error: ${response.statusCode} - ${response.body}';
          isLoading = false;
        });
      }
    } catch (e) {
      print("💥 Exception: $e");
      setState(() {
        error = 'Exception: $e';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Book Ticket')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Trip ID: ${widget.tripId}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text('Boarding Point ID: ${widget.bpId}', style: TextStyle(fontSize: 14)),
            Text('Dropping Point ID: ${widget.dpId}', style: TextStyle(fontSize: 14)),
            Text('Source ID: ${widget.sourceId}', style: TextStyle(fontSize: 14)),
            Text('Destination ID: ${widget.destId}', style: TextStyle(fontSize: 14)),
            SizedBox(height: 16),
            ...widget.selectedSeats.asMap().entries.map((entry) {
              int index = entry.key;
              String seat = entry.value;
              return Card(
                margin: EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Seat: $seat ${index == 0 ? '(Primary)' : ''}', style: TextStyle(fontWeight: FontWeight.bold)),
                      TextField(
                        decoration: InputDecoration(labelText: 'Name *', border: OutlineInputBorder()),
                        onChanged: (v) => setState(() => passengers[index]['name'] = v),
                      ),
                      SizedBox(height: 8),
                      TextField(
                        decoration: InputDecoration(labelText: 'Age *', border: OutlineInputBorder()),
                        keyboardType: TextInputType.number,
                        onChanged: (v) => setState(() => passengers[index]['age'] = int.tryParse(v) ?? 0),
                      ),
                      SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: passengers[index]['gender'],
                        decoration: InputDecoration(labelText: 'Gender *', border: OutlineInputBorder()),
                        items: ['MALE', 'FEMALE'].map((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),
                        onChanged: (v) => setState(() {
                          passengers[index]['gender'] = v ?? 'MALE';
                          passengers[index]['title'] = v == 'FEMALE' ? 'Ms' : 'Mr';
                        }),
                      ),
                      SizedBox(height: 8),
                      TextField(
                        decoration: InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                        onChanged: (v) => setState(() => passengers[index]['email'] = v),
                      ),
                      SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: passengers[index]['idType'],
                        decoration: InputDecoration(labelText: 'ID Type *', border: OutlineInputBorder()),
                        items: ['AADHAR', 'PAN_CARD', 'VOTER_CARD', 'PASSPORT', 'DRIVING_LICENCE'].map((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value.replaceAll('_', ' ')),
                          );
                        }).toList(),
                        onChanged: (v) => setState(() => passengers[index]['idType'] = v ?? 'AADHAR'),
                      ),
                      SizedBox(height: 8),
                      TextField(
                        decoration: InputDecoration(labelText: 'ID Number *', border: OutlineInputBorder()),
                        onChanged: (v) => setState(() => passengers[index]['idNumber'] = v),
                      ),
                      SizedBox(height: 8),
                      TextField(
                        decoration: InputDecoration(labelText: 'Mobile *', border: OutlineInputBorder()),
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                        onChanged: (v) => setState(() => passengers[index]['mobile'] = v),
                      ),
                      TextField(
                        decoration: InputDecoration(labelText: 'Address *', border: OutlineInputBorder()),
                        onChanged: (v) => setState(() => passengers[index]['address'] = v),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
            SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: isLoading ? null : blockTicket,
                child: isLoading 
                  ? CircularProgressIndicator(color: Colors.white)
                  : Text('Book Ticket'),
              ),
            ),
            if (error.isNotEmpty) 
              Padding(
                padding: const EdgeInsets.only(top: 16.0),
                child: Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    border: Border.all(color: Colors.red.shade200),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    error, 
                    style: TextStyle(color: Colors.red.shade700),
                  ),
                ),
              ),
            if (blockId.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16.0),
                child: Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    border: Border.all(color: Colors.green.shade200),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Success!',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade700,
                        ),
                      ),
                      Text(
                        'Block ID: $blockId',
                        style: TextStyle(color: Colors.green.shade700),
                      ),
                      Text(
                        'You have 8 minutes to confirm this booking.',
                        style: TextStyle(color: Colors.green.shade600),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
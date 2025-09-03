import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:oauth1/oauth1.dart' as oauth1;
import 'block_ticket_screen.dart'; // Import new screen

class SeatLayoutScreen extends StatefulWidget {
  final String tripId;
  final int? bpId; // Boarding point ID (from CitiesScreen)
  final int? dpId; // Dropping point ID (from CitiesScreen)
  final int? sourceId; // Source ID from API response
  final int? destId;   // Destination ID from API response

  SeatLayoutScreen({
    required this.tripId, 
    this.bpId, 
    this.dpId,
    this.sourceId, // Add source ID parameter
    this.destId,   // Add destination ID parameter
  });

  @override
  _SeatLayoutScreenState createState() => _SeatLayoutScreenState();
}

class _SeatLayoutScreenState extends State<SeatLayoutScreen> {
  List<dynamic> seatLayout = [];
  List<String> selectedSeats = []; // Track selected seats
  bool isLoading = true;
  String error = '';
  Map<String, dynamic> boardingPoints = {}; // Change to Map for single object
  Map<String, dynamic> droppingPoints = {}; // Add dropping points
  int? selectedBpId; // Selected boarding point ID
  int? selectedDpId; // Selected dropping point ID
  Map<String, Map<String, dynamic>> seatData = {}; // Store seat fare/ladies seat data

  @override
  void initState() {
    super.initState();
    fetchSeatLayout();
    if (widget.bpId == null || widget.dpId == null) fetchBoardingPoints(); // Fetch BPDP if not passed
  }

  Future<void> fetchBoardingPoints() async {
    final consumerKey = dotenv.env['CONSUMER_KEY'] ?? '';
    final consumerSecret = dotenv.env['CONSUMER_SECRET'] ?? '';

    final platform = oauth1.Platform('', '', '', oauth1.SignatureMethods.hmacSha1);
    final clientCredentials = oauth1.ClientCredentials(consumerKey, consumerSecret);
    final client = oauth1.Client(platform.signatureMethod, clientCredentials, null);

    try {
      final response = await client.get(
          Uri.parse('http://api.seatseller.travel/bpdpDetails?id=${widget.tripId}'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print("🚌 BPDP Response: $data"); // Debug the full response
        setState(() {
          boardingPoints = data['boardingPoints'] ?? {};
          droppingPoints = data['droppingPoints'] ?? {};
          // Parse id as int, handle if it's a string
          selectedBpId = widget.bpId ?? int.tryParse(boardingPoints['id']?.toString() ?? '') as int?;
          selectedDpId = widget.dpId ?? int.tryParse(droppingPoints['id']?.toString() ?? '') as int?;
        });
      } else {
        setState(() {
          error = 'BPDP Error: ${response.statusCode} - ${response.body}';
        });
      }
    } catch (e) {
      setState(() {
        error = 'BPDP Exception: $e';
      });
    }
  }

  Future<void> fetchSeatLayout() async {
    final consumerKey = dotenv.env['CONSUMER_KEY'] ?? '';
    final consumerSecret = dotenv.env['CONSUMER_SECRET'] ?? '';

    final platform = oauth1.Platform('', '', '', oauth1.SignatureMethods.hmacSha1);
    final clientCredentials = oauth1.ClientCredentials(consumerKey, consumerSecret);
    final client = oauth1.Client(platform.signatureMethod, clientCredentials, null);

    try {
      final response = await client.post(
        Uri.parse('http://api.seatseller.travel/tripdetailsV2'),
        body: json.encode({
          'inventoryId': int.parse(widget.tripId),
          'bpId': selectedBpId ?? widget.bpId,
          'dpId': selectedDpId ?? widget.dpId,
        }),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print("🪑 Seat Layout Response: $data");
        
        // Store seat data for fare and ladies seat info
        final seats = data['seats'] ?? [];
        Map<String, Map<String, dynamic>> tempSeatData = {};
        
        for (var seat in seats) {
          String seatName = seat['name']?.toString() ?? '';
          tempSeatData[seatName] = {
            'fare': seat['fare'] ?? 1000.0,
            'ladiesSeat': seat['ladiesSeat']?.toString() ?? 'false',
          };
        }
        
        setState(() {
          seatLayout = seats;
          seatData = tempSeatData;
          isLoading = false;
        });
      } else {
        setState(() {
          error = 'Error: ${response.statusCode} - ${response.body}';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = 'Exception: $e';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Seat Layout')),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : error.isNotEmpty
              ? Center(child: Text(error))
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(10.0),
                      child: Text(
                        'Selected Seats: ${selectedSeats.join(', ')}',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                    if (boardingPoints.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.all(10.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Boarding Point: ${boardingPoints['locationName'] ?? 'N/A'} (ID: ${boardingPoints['id'] ?? 'N/A'})',
                              style: TextStyle(fontSize: 16),
                            ),
                            Text(
                              'Dropping Point: ${droppingPoints['locationName'] ?? 'N/A'} (ID: ${droppingPoints['id'] ?? 'N/A'})',
                              style: TextStyle(fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(10.0),
                        child: GridView.builder(
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 5,
                            childAspectRatio: 1,
                            crossAxisSpacing: 5,
                            mainAxisSpacing: 5,
                          ),
                          itemCount: seatLayout.length,
                          itemBuilder: (context, index) {
                            final seat = seatLayout[index];
                            bool isAvailable =
                                seat['available'].toString().toLowerCase() == "true";
                            bool isLadies =
                                seat['ladiesSeat'].toString().toLowerCase() == "true";
                            String seatName = seat['name']?.toString() ?? '';
                            final isSelected = selectedSeats.contains(seatName);

                            return GestureDetector(
                              onTap: isAvailable
                                  ? () {
                                      setState(() {
                                        if (isSelected) {
                                          selectedSeats.remove(seatName);
                                        } else {
                                          selectedSeats.add(seatName);
                                        }
                                      });
                                    }
                                  : null,
                              child: Card(
                                color: isAvailable
                                    ? (isSelected
                                        ? Colors.blue[300]
                                        : (isLadies ? Colors.pink[300] : Colors.green[400]))
                                    : Colors.red[300],
                                child: Center(
                                  child: Text(
                                    seatName.toUpperCase(),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(10.0),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: selectedSeats.isNotEmpty && selectedBpId != null && selectedDpId != null
                              ? () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => BlockTicketScreen(
                                        tripId: widget.tripId,
                                        selectedSeats: selectedSeats,
                                        doj: DateTime.now()
                                            .toIso8601String()
                                            .split('T')[0],
                                        bpId: selectedBpId!,
                                        dpId: selectedDpId!,
                                        sourceId: widget.sourceId,  // Pass source ID
                                        destId: widget.destId,      // Pass destination ID
                                        seatData: seatData,         // Pass seat data
                                      ),
                                    ),
                                  );
                                }
                              : null,
                          child: Text('Proceed'),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
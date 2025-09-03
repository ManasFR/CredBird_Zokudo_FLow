import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:oauth1/oauth1.dart' as oauth1;
import 'package:shared_preferences/shared_preferences.dart';
import 'seat_layout.dart';

class CitiesScreen extends StatefulWidget {
  @override
  _CitiesScreenState createState() => _CitiesScreenState();
}

class _CitiesScreenState extends State<CitiesScreen> {
  List<dynamic> allCities = [];
  List<dynamic> filteredCities = [];
  bool isLoading = true;
  String error = '';
  int? selectedSourceId;
  int? selectedDestId;
  DateTime selectedDate = DateTime.now();
  List<dynamic> trips = [];
  bool isSearching = false;

  TextEditingController sourceController = TextEditingController();
  TextEditingController destController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadCities();
  }

  Future<void> loadCities() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString("cached_cities");

    if (cached != null) {
      setState(() {
        allCities = json.decode(cached);
        filteredCities = allCities;
        isLoading = false;
      });
    } else {
      await fetchCities();
    }
  }

  Future<void> fetchCities() async {
    final consumerKey = dotenv.env['CONSUMER_KEY'] ?? '';
    final consumerSecret = dotenv.env['CONSUMER_SECRET'] ?? '';

    final platform = oauth1.Platform('', '', '', oauth1.SignatureMethods.hmacSha1);
    final clientCredentials = oauth1.ClientCredentials(consumerKey, consumerSecret);
    final client = oauth1.Client(platform.signatureMethod, clientCredentials, null);

    try {
      final response = await client.get(Uri.parse('http://api.seatseller.travel/cities'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        List<dynamic> cities = [];
        if (data is Map && data['cities'] is List) {
          cities = data['cities'];
        } else if (data is List) {
          cities = data;
        }

        if (cities.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          prefs.setString("cached_cities", json.encode(cities));

          setState(() {
            allCities = cities;
            filteredCities = cities;
            isLoading = false;
          });
        } else {
          setState(() {
            error = 'Unexpected cities response format';
            isLoading = false;
          });
        }
      } else {
        setState(() {
          error = 'Error: ${response.statusCode}';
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

  void openCitySelector(bool isSource) {
    TextEditingController searchController = TextEditingController();
    List<dynamic> tempList = allCities;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setStateSB) {
            void searchCity(String query) {
              final results = allCities.where((city) {
                final name = city['name']?.toLowerCase() ?? '';
                return name.contains(query.toLowerCase());
              }).toList();
              setStateSB(() {
                tempList = results;
              });
            }

            return Dialog(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: TextField(
                      controller: searchController,
                      decoration: InputDecoration(
                        hintText: "Search city...",
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onChanged: searchCity,
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: tempList.length,
                      itemBuilder: (ctx, index) {
                        final city = tempList[index];
                        return ListTile(
                          title: Text(city['name']),
                          onTap: () {
                            setState(() {
                              if (isSource) {
                                selectedSourceId = int.tryParse(city['id'].toString());
                                sourceController.text = city['name'];
                              } else {
                                selectedDestId = int.tryParse(city['id'].toString());
                                destController.text = city['name'];
                              }
                            });
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> fetchTrips() async {
  if (selectedSourceId == null || selectedDestId == null) {
    setState(() {
      error = 'Please select source and destination';
    });
    return;
    }

    setState(() {
        isSearching = true;
        error = '';
    });

    final consumerKey = dotenv.env['CONSUMER_KEY'] ?? '';
    final consumerSecret = dotenv.env['CONSUMER_SECRET'] ?? '';

    final platform = oauth1.Platform('', '', '', oauth1.SignatureMethods.hmacSha1);
    final clientCredentials = oauth1.ClientCredentials(consumerKey, consumerSecret);
    final client = oauth1.Client(platform.signatureMethod, clientCredentials, null);

    try {
        final url =
            'http://api.seatseller.travel/availabletrips?source=$selectedSourceId&destination=$selectedDestId&doj=${selectedDate.toIso8601String().split('T')[0]}';

        print("📗 Fetching trips from: $url");
        final response = await client.get(Uri.parse(url));

        print("📡 Response Status: ${response.statusCode}");

        /// Yaha pura JSON pretty format me print hoga
        try {
        final parsed = json.decode(response.body);
        const JsonEncoder encoder = JsonEncoder.withIndent('  ');
        print("📦 Full Trips Response:\n${encoder.convert(parsed)}");
        } catch (e) {
        print("⚠️ Raw Response Body (Not JSON): ${response.body}");
        }

        if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is Map && data['availableTrips'] is List) {
  final tripsList = data['availableTrips'];

  if (tripsList.isNotEmpty) {
    // Ek hi trip ka detail pretty print karenge
    const JsonEncoder encoder = JsonEncoder.withIndent('  ');
    print("🚌 First Trip Detail:\n${encoder.convert(tripsList[0])}");

    // Sirf keys bhi dekh sakte
    print("🗝️ Keys in first trip object: ${tripsList[0].keys}");
  }

  setState(() {
    trips = tripsList;
    isSearching = false;
  });
}


    } else {
      setState(() {
        error = 'Error: ${response.statusCode}';
        isSearching = false;
      });
    }
  } catch (e) {
    print("💥 Exception: $e");
    setState(() {
      error = 'Exception: $e';
      isSearching = false;
    });
  }
}


  @override
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('🚌 RedBus Search')),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : error.isNotEmpty
              ? Center(child: Text(error))
              : Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      TextField(
                        controller: sourceController,
                        readOnly: true,
                        onTap: () => openCitySelector(true),
                        decoration: InputDecoration(
                          labelText: "Select Source",
                          prefixIcon: Icon(Icons.location_on),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      SizedBox(height: 12),
                      TextField(
                        controller: destController,
                        readOnly: true,
                        onTap: () => openCitySelector(false),
                        decoration: InputDecoration(
                          labelText: "Select Destination",
                          prefixIcon: Icon(Icons.flag),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      SizedBox(height: 12),
                      TextButton.icon(
                        icon: Icon(Icons.date_range),
                        onPressed: () async {
                          final pickedDate = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime.now(),
                            lastDate: DateTime(2026),
                          );
                          if (pickedDate != null) {
                            setState(() {
                              selectedDate = pickedDate;
                            });
                          }
                        },
                        label: Text(
                          'Date: ${selectedDate.toLocal().toString().split(' ')[0]}',
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                      SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: fetchTrips,
                        icon: Icon(Icons.search),
                        label: Text('Search Trips'),
                        style: ElevatedButton.styleFrom(
                          minimumSize: Size(double.infinity, 48),
                        ),
                      ),
                      SizedBox(height: 16),
                      isSearching
                          ? Center(child: CircularProgressIndicator())
                          : trips.isEmpty
                              ? Expanded(
                                  child: Center(
                                    child: Text("No trips found. Try different cities."),
                                  ),
                                )
                              : Expanded(
                                  child: ListView.builder(
                                    itemCount: trips.length,
                                    itemBuilder: (context, index) {
                                      final trip = trips[index];
                                      return Card(
                                        margin: EdgeInsets.symmetric(vertical: 8),
                                        elevation: 2,
                                        child: ListTile(
                                          title: Text(trip['busType'] ?? 'Unknown Bus'),
                                          subtitle: Text(
                                              'Fare: ${trip['fares'] ?? 'N/A'} | Seats: ${trip['availableSeats'] ?? 0}'),
                                          trailing: Text(
                                              'Dep: ${trip['departureTime'] ?? 'N/A'}'),
                                          onTap: () {
                                            final tripId = trip['id'].toString();
                                            // API response se source/destination IDs extract karte hain
                                            final sourceId = int.tryParse(trip['source']?.toString() ?? '');
                                            final destId = int.tryParse(trip['destination']?.toString() ?? '');
                                            
                                            Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                builder: (context) => SeatLayoutScreen(
                                                  tripId: tripId,
                                                  sourceId: sourceId, // Pass source ID
                                                  destId: destId,     // Pass destination ID
                                                ),
                                                ),
                                            );
                                            }

                                        ),
                                      );
                                    },
                                  ),
                                ),
                    ],
                  ),
                ),
    );
  }

}
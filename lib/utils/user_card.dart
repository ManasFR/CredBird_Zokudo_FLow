import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:credbird/viewmodel/authentication_provider.dart';
import 'physical_card.dart'; // Import PhysicalCardRequest
import 'card_load.dart'; // Import PhysicalCardRequest

class UserCard extends StatefulWidget {
  final String userHashId;
  final String proxyCardNumber;

  const UserCard({
    super.key,
    required this.userHashId,
    required this.proxyCardNumber,
  });

  @override
  State<UserCard> createState() => _UserCardState();
}

class _UserCardState extends State<UserCard> with TickerProviderStateMixin {
  List<dynamic> cards = [];
  bool isLoading = true;
  String errorMessage = '';
  Map<String, dynamic> theme = {
    "button_highlight": const Color(0xFF6200EE),
    "scaffold_background": Colors.white,
    "text_color": Colors.black,
    "card_border": Colors.grey.shade300,
    "positive_amount": Colors.green,
    "negative_amount": Colors.red,
  };
  bool isFrontSide = true;
  late AnimationController _controller;
  late Animation<double> _animation;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          isFrontSide = false;
        });
      } else if (status == AnimationStatus.dismissed) {
        setState(() {
          isFrontSide = true;
        });
      }
    });
    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(_controller);
    _tabController = TabController(length: 2, vsync: this);
    _fetchCardList();
  }

  @override
  void dispose() {
    _controller.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchCardList() async {
    final authViewModel = Provider.of<AuthViewModel>(context, listen: false);
    final userEmail = authViewModel.userEmail;

    if (userEmail != null && userEmail.isNotEmpty) {
      try {
        final response = await Supabase.instance.client
            .from('user_card')
            .select()
            .eq('user_email', userEmail.trim().toLowerCase())
            .eq('user_hash_id', widget.userHashId)
            .eq('proxy_card_number', widget.proxyCardNumber);

        if (response.isNotEmpty) {
          List<dynamic> enrichedCards = [];
          for (var card in response) {
            final proxyCardNumber = card['proxy_card_number'] ?? '';
            String amount = card['balance']?.toString() ?? '50.0';

            try {
              final loadResponse =
                  await Supabase.instance.client
                      .from('card_load_zokudo')
                      .select('source_amount')
                      .eq('proxy_card_number', proxyCardNumber)
                      .maybeSingle();

              if (loadResponse != null &&
                  loadResponse['source_amount'] != null) {
                amount = loadResponse['source_amount'].toString();
                debugPrint(
                  "[FETCH CARD LIST] Found source_amount: $amount for proxy_card_number: $proxyCardNumber",
                );
              } else {
                debugPrint(
                  "[FETCH CARD LIST] No source_amount found for proxy_card_number: $proxyCardNumber",
                );
              }
            } catch (e) {
              debugPrint("[FETCH CARD LIST] Error fetching source_amount: $e");
            }

            enrichedCards.add({...card, 'amount': amount});
          }

          setState(() {
            cards = enrichedCards;
            isLoading = false;
          });
        } else {
          setState(() {
            isLoading = false;
            errorMessage = 'No cards found in database';
          });
        }
      } catch (e) {
        debugPrint('Error fetching cards from Supabase: $e');
        setState(() {
          isLoading = false;
          errorMessage = 'Error fetching cards';
        });
      }
    } else {
      await _fetchCardListFromApi();
    }
  }

  Future<void> _fetchCardListFromApi() async {
    final token = await _fetchAuthToken();
    if (token == null) {
      setState(() {
        isLoading = false;
        errorMessage = 'Failed to get token';
      });
      return;
    }

    final baseUrl = dotenv.env['BASE_URL'];
    final programUrl = dotenv.env['PROGRAM_URL'];

    if (baseUrl == null || programUrl == null) {
      setState(() {
        isLoading = false;
        errorMessage = 'API config missing';
      });
      return;
    }

    final url =
        '$baseUrl/card-service/$programUrl/api/v1/getCardListBasedOnfilter';
    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };

    final today = DateTime.now();
    final lastMonth = today.subtract(const Duration(days: 30));
    final dateFormat = DateFormat('dd/MM/yyyy');
    final dateRange =
        '${dateFormat.format(lastMonth)} - ${dateFormat.format(today)}';

    final requestBody = {
      'page': 0,
      'size': 100000,
      'kit_no': widget.proxyCardNumber,
      'card_type': '',
      'card_status': 'ACTIVE',
      'date_range': dateRange,
    };

    debugPrint('Card List Request: ${jsonEncode(requestBody)}');

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(requestBody),
      );
      debugPrint(
        'Card List Response: ${response.statusCode} - ${response.body}',
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final allCards = data['cards_list']['content'] as List<dynamic>;
        final filteredCards =
            allCards
                .where((card) => card['customer_hash_id'] == widget.userHashId)
                .toList();
        setState(() {
          cards = filteredCards;
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
          errorMessage = 'Failed: ${response.statusCode}';
        });
      }
    } catch (e) {
      debugPrint('Error: $e');
      setState(() {
        isLoading = false;
        errorMessage = 'Error fetching cards';
      });
    }
  }

  Future<String?> _fetchAuthToken() async {
    final baseUrl = dotenv.env['BASE_URL'];
    final programUrl = dotenv.env['PROGRAM_URL'];
    final username = dotenv.env['ZOKUDO_USER'];
    final password = dotenv.env['ZOKUDO_PASS'];

    if (baseUrl == null ||
        programUrl == null ||
        username == null ||
        password == null) {
      debugPrint('Error: API configuration missing in .env file');
      return null;
    }

    final tokenUrl = '$baseUrl/product-service/token/createToken';
    final headers = {
      'ProgramUrl': programUrl,
      'Authorization':
          'Basic ${base64Encode(utf8.encode('$username:$password'))}',
    };

    try {
      final response = await http.get(Uri.parse(tokenUrl), headers: headers);
      if (response.statusCode == 200) {
        final responseBody = jsonDecode(response.body);
        final token = responseBody['authorization_token']?.toString();
        return token?.replaceFirst('Bearer ', '');
      }
      return null;
    } catch (e) {
      debugPrint('Error fetching token: $e');
      return null;
    }
  }

  void _flipCard() {
    if (_controller.isCompleted) {
      _controller.reverse();
    } else {
      _controller.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E3A8A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A8A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'My card',
          style: TextStyle(color: Colors.white, fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Text(
                  'Total Balance',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  cards.isNotEmpty
                      ? '\$${cards.first['amount'] ?? '123,000'}'
                      : '\$123,000',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'KYC verified now you can use card',
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicator: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      indicatorSize: TabBarIndicatorSize.tab,
                      labelColor: Colors.black,
                      unselectedLabelColor: Colors.grey,
                      dividerColor: Colors.transparent,
                      tabs: [
                        Tab(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('Virtual cards'),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1E3A8A),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  cards.length.toString(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Tab(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Physical card'),
                              SizedBox(width: 8),
                              CircleAvatar(
                                radius: 10,
                                backgroundColor: Colors.grey,
                                child: Text(
                                  '0',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child:
                        isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : errorMessage.isNotEmpty
                            ? Center(
                              child: Text(
                                errorMessage,
                                style: const TextStyle(color: Colors.red),
                              ),
                            )
                            : TabBarView(
                              controller: _tabController,
                              children: [
                                buildVirtualCardTab(),
                                buildPhysicalCardTab(),
                              ],
                            ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildVirtualCardTab() {
    if (cards.isEmpty) {
      return const Center(child: Text('No virtual cards found'));
    }

    final card = cards.first;
    final maskCardNumber = card['mask_card_number'] ?? 'N/A';
    final kitNumber = card['proxy_card_number'] ?? 'N/A';
    final expiryDate = card['expiry_date'] ?? 'N/A';
    final amount = card['amount'] ?? '50.0';

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Balance:',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              Text(
                '\$${amount}',
                style: const TextStyle(
                  fontSize: 16,
                  color: Color(0xFF1E3A8A),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onHorizontalDragEnd: (details) => _flipCard(),
            child: AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                return Transform(
                  transform: Matrix4.rotationY(_animation.value * 3.14159),
                  alignment: Alignment.center,
                  child:
                      isFrontSide
                          ? Image.asset(
                            'assets/card.png', // Replace with your front image
                            height: 250,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          )
                          : Image.asset(
                            'assets/card_b.png', // Replace with your back image
                            height: 250,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton.icon(
              onPressed: _flipCard,
              icon: const Icon(Icons.flip),
              label: const Text('Flip it'),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.grey),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          const SizedBox(height: 30),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildActionButton('assets/Lock.png', 'Lock card'),
              _buildActionButton('assets/Manage.png', 'Manage card'),
              _buildActionButton('assets/Add_fund.png', 'Add funds'),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            '',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.builder(
              itemCount: 5, // Adjust based on your data
              itemBuilder: (context, index) {
                return ListTile(
                  leading: const Icon(Icons.payment),
                  title: Text('Payment ${index + 1}'),
                  subtitle: Text(
                    'Date: ${DateTime.now().toString().substring(0, 10)}',
                  ),
                  trailing: Text('\$${(index + 1) * 10}.00'),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget buildPhysicalCardTab() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Balance:',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              Text(
                '\$0.00',
                style: TextStyle(
                  fontSize: 16,
                  color: Color(0xFF1E3A8A),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Stack(
            children: [
              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  image: const DecorationImage(
                    image: AssetImage('assets/card.png'),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.black.withOpacity(0.1),
                      Colors.black.withOpacity(0.3),
                    ],
                  ),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "ZOKUDO",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Image.asset(
                          'assets/card.png',
                          height: 20,
                          color: Colors.white,
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 30,
                          width: 40,
                          decoration: BoxDecoration(
                            color: Colors.amber,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "•••• •••• •••• ••••",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                letterSpacing: 2,
                              ),
                            ),
                            Text(
                              "RuPay",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (context) => PhysicalCardRequest(
                          userHashId: widget.userHashId,
                          proxyCardNumber: widget.proxyCardNumber,
                          pocketName: 'Default Pocket',
                        ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E3A8A),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text(
                'Apply for physical card',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(
    String imagePath,
    String label, {
    bool isNetwork = false,
  }) {
    return GestureDetector(
      onTap: () {
        if (label == 'Add funds') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (context) =>
                      const CardLoadForm(userHashId: '', proxyCardNumber: ''),
            ),
          );
        }
      },
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(12),
            ),
            child:
                isNetwork
                    ? Image.network(imagePath, width: 36, height: 36)
                    : Image.asset(imagePath, width: 36, height: 36),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}

class CardViewModel2 {
  final String cardNumber;
  final String cardHolder;
  final String expiryDate;
  final String cvv;

  CardViewModel2({
    required this.cardNumber,
    required this.cardHolder,
    required this.expiryDate,
    required this.cvv,
  });
}

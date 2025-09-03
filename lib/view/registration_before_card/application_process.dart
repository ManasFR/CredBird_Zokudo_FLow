import 'package:flutter/material.dart';
import 'verify_camera.dart';

class ApplicationProcessScreen extends StatelessWidget {
  const ApplicationProcessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFEB3B), // Yellow background
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Application is being processed",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    "Your application is being reviewed.\nOnce your identity is verified, you will be updated",
                    style: TextStyle(fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 30),
                  Image.asset(
                    'assets/images/magnifying.webp', // 🟡 Make sure this image is added in assets
                    height: 120,
                  ),
                  const SizedBox(height: 30),
                  ElevatedButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const VerifyCameraScreen()),
    );
  },
  style: ElevatedButton.styleFrom(
    backgroundColor: Colors.black,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
  ),
  child: const Text('Continue', style: TextStyle(color: Colors.white)),
),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

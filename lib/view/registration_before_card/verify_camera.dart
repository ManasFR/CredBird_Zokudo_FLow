import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'pan_card_process.dart';


class VerifyCameraScreen extends StatefulWidget {
  const VerifyCameraScreen({super.key});

  @override
  State<VerifyCameraScreen> createState() => _VerifyCameraScreenState();
}

class _VerifyCameraScreenState extends State<VerifyCameraScreen> {
  File? _image;

  Future<void> _pickSelfie() async {
    final pickedFile = await ImagePicker().pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
    );

    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center, // ✅ Center everything
            children: [
              const Text(
                "Verifying",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.indigo,
                ),
              ),
              const SizedBox(height: 40),

              // 📸 Selfie Circle
              GestureDetector(
                onTap: _pickSelfie,
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.brown, width: 6),
                    image: _image != null
                        ? DecorationImage(image: FileImage(_image!), fit: BoxFit.cover)
                        : const DecorationImage(
                            image: AssetImage('assets/images/selfie_placeholder.png'),
                            fit: BoxFit.cover,
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 20),
              const Text(
                "checking your selfie",
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 40),

              // ✅ Verify Button
              ElevatedButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => PanCardScreen()),
    );
  },
  style: ElevatedButton.styleFrom(
    backgroundColor: Colors.green,
    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  ),
  child: const Text("Verify", style: TextStyle(color: Colors.white)),
),


              const SizedBox(height: 40),

              // 📷 Powered by HyperVerge
              const Column(
                children: [
                  Icon(Icons.camera_alt_outlined, size: 40, color: Colors.grey),
                  SizedBox(height: 8),
                  Text("powered by HyperVerge", style: TextStyle(fontSize: 12)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

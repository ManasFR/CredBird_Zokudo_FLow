import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: PanCardScreen(),
    );
  }
}

class PanCardScreen extends StatefulWidget {
  @override
  State<PanCardScreen> createState() => _PanCardScreenState();
}

class _PanCardScreenState extends State<PanCardScreen> {
  File? _capturedImage;

  Future<void> _openCamera(BuildContext context) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.camera);

    if (pickedFile != null) {
      setState(() {
        _capturedImage = File(pickedFile.path);
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No image captured.')),
      );
    }
  }

  void _openDirectory(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Opening Directory...')),
    );
  }

  void _navigateToVerify(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => VerifyScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.grey),
          onPressed: () {},
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'PAN Card front side Capture Tips',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 20),
            Text(
              'Ensure a clear picture of PAN Card to get approved faster',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 30),
            _capturedImage != null
                ? Image.file(_capturedImage!, height: 200)
                : Image.asset('assets/images/phone_hold.png', height: 200),
            SizedBox(height: 30),
            ElevatedButton(
              onPressed: () => _openCamera(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF4B5EAA),
                minimumSize: Size(double.infinity, 50),
              ),
              child: Text('Capture Photo'),
            ),
            SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => _openDirectory(context),
              style: OutlinedButton.styleFrom(
                minimumSize: Size(double.infinity, 50),
                side: BorderSide(color: Color(0xFF4B5EAA)),
              ),
              child: Text('Upload Document'),
            ),
            SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => _navigateToVerify(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                minimumSize: Size(double.infinity, 50),
              ),
              child: Text('Verify'),
            ),
            SizedBox(height: 10),
            Text(
              'powered by HyperVerge',
              style: TextStyle(color: Colors.green, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class VerifyScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Verify Screen')),
      body: Center(child: Text('Verification Process (Dummy)')),
    );
  }
}

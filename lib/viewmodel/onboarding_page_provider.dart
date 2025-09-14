import 'package:flutter/material.dart';
import 'package:introduction_screen/introduction_screen.dart';

class OnboardPageProvider extends ChangeNotifier {
  final List<PageViewModel> _list = [
    PageViewModel(
      title: "Payments Made Easy",
      body: "Send and receive money with just a few taps",
      image: Container(
        height: 200,
        child: Image.asset(
          'assets/payments.png', 
          height: 180,
          fit: BoxFit.contain,
        ),
      ),
      decoration: PageDecoration(
        titleTextStyle: TextStyle(
          fontSize: 24.0,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1E88E5),
        ),
        bodyTextStyle: TextStyle(
          fontSize: 16.0,
          color: Colors.black54,
          height: 1.4,
        ),
        bodyAlignment: Alignment.center,
        titlePadding: EdgeInsets.only(top: 20),
        imagePadding: EdgeInsets.only(top: 50, bottom: 50),
        pageColor: Colors.white,
        contentMargin: EdgeInsets.symmetric(horizontal: 20),
        footerPadding: EdgeInsets.all(20),
      ),
      footer: Container(
        width: double.infinity,
        height: 50,
        margin: EdgeInsets.symmetric(horizontal: 20),
        child: ElevatedButton(
          onPressed: () {}, // This will be handled by IntroductionScreen
          style: ElevatedButton.styleFrom(
            backgroundColor: Color(0xFF1E88E5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            elevation: 0,
          ),
          child: Text(
            'Continue',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
    ),
    PageViewModel(
      title: "Card Options",
      body: "Generate card options for secure online payments",
      image: Container(
        height: 200,
        child: Image.asset(
          'assets/mastercardLogo.png',
          height: 180,
          fit: BoxFit.contain,
        ),
      ),
      decoration: PageDecoration(
        titleTextStyle: TextStyle(
          fontSize: 24.0,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1E88E5),
        ),
        bodyTextStyle: TextStyle(
          fontSize: 16.0,
          color: Colors.black54,
          height: 1.4,
        ),
        bodyAlignment: Alignment.center,
        titlePadding: EdgeInsets.only(top: 20),
        imagePadding: EdgeInsets.only(top: 50, bottom: 50),
        pageColor: Colors.white,
        contentMargin: EdgeInsets.symmetric(horizontal: 20),
        footerPadding: EdgeInsets.all(20),
      ),
      footer: Container(
        width: double.infinity,
        height: 50,
        margin: EdgeInsets.symmetric(horizontal: 20),
        child: ElevatedButton(
          onPressed: () {}, // This will be handled by IntroductionScreen
          style: ElevatedButton.styleFrom(
            backgroundColor: Color(0xFF1E88E5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            elevation: 0,
          ),
          child: Text(
            'Continue',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
    ),
    PageViewModel(
      title: "Remit Safely",
      body: "Send money home with competitive exchange rates",
      image: Container(
        height: 200,
        child: Image.asset(
          'assets/remitannce.png',
          height: 180,
          fit: BoxFit.contain,
        ),
      ),
      decoration: PageDecoration(
        titleTextStyle: TextStyle(
          fontSize: 24.0,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1E88E5),
        ),
        bodyTextStyle: TextStyle(
          fontSize: 16.0,
          color: Colors.black54,
          height: 1.4,
        ),
        bodyAlignment: Alignment.center,
        titlePadding: EdgeInsets.only(top: 20),
        imagePadding: EdgeInsets.only(top: 50, bottom: 50),
        pageColor: Colors.white,
        contentMargin: EdgeInsets.symmetric(horizontal: 20),
        footerPadding: EdgeInsets.all(20),
      ),
      footer: Container(
        width: double.infinity,
        height: 50,
        margin: EdgeInsets.symmetric(horizontal: 20),
        child: ElevatedButton(
          onPressed: () {}, // This will be handled by IntroductionScreen
          style: ElevatedButton.styleFrom(
            backgroundColor: Color(0xFF1E88E5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            elevation: 0,
          ),
          child: Text(
            'Continue',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
    ),
  ];

  List<PageViewModel> get list => _list;
}
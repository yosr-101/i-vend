/*import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'join_mvt.dart'; // Main app screen

class Screen1 extends StatefulWidget {
  const Screen1({Key? key}) : super(key: key);

  @override
  _Screen1State createState() => _Screen1State();
}

class _Screen1State extends State<Screen1> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  final List<String> texts = [
    "Turn your cans and bottles into coins.",
    "Buy snacks, drinks and more with your coins.",
    "Help the environment while earning rewards!"
  ];

  Future<void> _completeOnboarding() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasSeenOnboarding', true);
    // Navigate to join_mvt.dart (main screen)
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const JoinMvt()),
    );
  }

  void _nextPage() {
    if (_currentIndex < texts.length - 1) {
      setState(() {
        _currentIndex++;
        _pageController.animateToPage(
          _currentIndex,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      });
    } else {
      // Last page reached: finish onboarding.
      _completeOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Use a Column so we can position the button and PageView separately
      body: Column(
        children: [
          // PageView takes most of the available height.
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: texts.length,
              itemBuilder: (context, index) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Logo at the top
                    Padding(
                      padding: const EdgeInsets.only(top: 300),
                      child: Image.asset(
                        'assets/images/logo1.png',
                        height: 150,
                      ),
                    ),
                    // Spacer pushes the indicator and text lower
                    const Spacer(),
                    // Page Indicator
                    SmoothPageIndicator(
                      controller: _pageController,
                      count: texts.length,
                      effect: const ExpandingDotsEffect(
                        dotHeight: 6,
                        dotWidth: 6,
                        activeDotColor: Colors.green,
                        dotColor: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Main Text
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40.0),
                      child: Text(
                        texts[index],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                );
              },
            ),
          ),
          // Next Button (positioned a bit higher by reducing the bottom padding)
          Padding(
            padding: const EdgeInsets.only(bottom: 70.0),
            child: ElevatedButton(
              onPressed: _nextPage,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 80, vertical: 15),
              ),
              child: const Text(
                "Next",
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
*/
import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'join_mvt.dart'; // Main app screen

class Screen1 extends StatefulWidget {
  const Screen1({Key? key}) : super(key: key);

  @override
  _Screen1State createState() => _Screen1State();
}

class _Screen1State extends State<Screen1> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  final List<String> texts = [
    "Turn your cans and bottles into coins.",
    "Buy snacks, drinks and more with your coins.",
    "Help the environment while earning rewards!"
  ];

  final List<String> images = [
    "assets/images/coins.png",
    "assets/images/soda.png",
    "assets/images/earth.png"
  ];

  Future<void> _completeOnboarding() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasSeenOnboarding', true);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const JoinMvt()),
    );
  }

  void _nextPage() {
    if (_currentIndex < texts.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: texts.length,
              onPageChanged: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
              itemBuilder: (context, index) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Logo changes per slide
                    Padding(
                      padding: const EdgeInsets.only(top: 200),
                      child: Image.asset(
                        images[index], // Dynamically change image
                        height: 400,
                      ),
                    ),
                    const Spacer(),
                    // Page Indicator
                    SmoothPageIndicator(
                      controller: _pageController,
                      count: texts.length,
                      effect: const ExpandingDotsEffect(
                        dotHeight: 6,
                        dotWidth: 6,
                        activeDotColor: Colors.green,
                        dotColor: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Text
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40.0),
                      child: Text(
                        texts[index],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                );
              },
            ),
          ),
          // Next Button
          Padding(
            padding: const EdgeInsets.only(bottom: 70.0),
            child: ElevatedButton(
              onPressed: _nextPage,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 80, vertical: 15),
              ),
              child: Text(
                _currentIndex == texts.length - 1 ? "Get Started" : "Next",
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

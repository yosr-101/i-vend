/*import 'package:flutter/material.dart';

class ConfirmationScreen extends StatefulWidget {
  final String previousPage; // Identifies where the user came from

  ConfirmationScreen({required this.previousPage});

  @override
  _ConfirmationScreenState createState() => _ConfirmationScreenState();
}

class _ConfirmationScreenState extends State<ConfirmationScreen> {
  final TextEditingController _codeController = TextEditingController();
  final String correctCode = "123456"; // Change this to match your backend

  void _checkCode() {
    if (_codeController.text == correctCode) {
      // Navigate based on the previous page
      if (widget.previousPage == '/forgotPassword') {
        Navigator.pushReplacementNamed(
            context, '/resetpwd'); // Forgot Password → Page X
      } else if (widget.previousPage == '/personalInfo') {
        Navigator.pushReplacementNamed(
            context, '/accountCreated'); // Personal Info → Page Z
      } else if (widget.previousPage == '/changeEmail') {
        Navigator.pushReplacementNamed(
            context, '/resetEmail'); // Change Email → Reset Mail
      } else if (widget.previousPage == '/resetEmail') {
        // If the previous page was reset email, navigate to a confirmation page
        Navigator.pushReplacementNamed(
            context, '/mailchanged'); // Go to Account Created page
      }else if (widget.previousPage == '/changepwd') {
        // If the previous page was reset email, navigate to a confirmation page
        Navigator.pushReplacementNamed(
            context, '/resetpwd'); // Go to Account Created page
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _codeController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, letterSpacing: 8),
              decoration: InputDecoration(
                hintText: "Enter Confirmation Code",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.green, width: 2),
                ),
              ),
              onChanged: (value) {
                if (value.length == 6) {
                  _checkCode();
                }
              },
            ),
            SizedBox(height: 30),
            OutlinedButton(
              onPressed: () {
                // Navigate back to the previous page (Wrong Email case)
                Navigator.pushReplacementNamed(context, widget.previousPage);
              },
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
                side: BorderSide(color: Colors.green),
              ),
              child: Text("Wrong Email", style: TextStyle(color: Colors.green)),
            ),
            SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                // Handle resend code (You can implement the resend logic here)
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[800],
                padding: EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              child: Text("Resend", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}*/
import 'package:flutter/material.dart';

class ConfirmationScreen extends StatefulWidget {
  final String previousPage;

  ConfirmationScreen({required this.previousPage});

  @override
  _ConfirmationScreenState createState() => _ConfirmationScreenState();
}

class _ConfirmationScreenState extends State<ConfirmationScreen> {
  final List<TextEditingController> _controllers =
      List.generate(4, (index) => TextEditingController());
  final String correctCode = "1111";
  bool _wrongCode = false;
  int _resendCount = 0;
  bool _disableResend = false;

  void _checkCode() {
    String enteredCode = _controllers.map((e) => e.text).join();
    if (enteredCode.length == 4) {
      if (enteredCode == correctCode) {
        if (widget.previousPage == '/forgotPassword') {
          Navigator.pushReplacementNamed(context, '/resetpwd');
        } else if (widget.previousPage == '/personalInfo') {
          Navigator.pushReplacementNamed(context, '/accountCreated');
        } else if (widget.previousPage == '/changeEmail') {
          Navigator.pushReplacementNamed(context, '/resetEmail');
        } else if (widget.previousPage == '/resetEmail') {
          Navigator.pushReplacementNamed(context, '/mailchanged');
        } else if (widget.previousPage == '/changepwd') {
          Navigator.pushReplacementNamed(context, '/resetpwd');
        }
      } else {
        setState(() {
          _wrongCode = true;
        });
      }
    }
  }

  void _handleResend() {
    setState(() {
      _resendCount++;
      if (_resendCount >= 3) {
        _disableResend = true;
      }
    });
  }

  Widget _buildCodeBox(int index) {
    return Container(
      width: 50,
      height: 50,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _controllers[index].text.isNotEmpty
            ? Colors.grey[800]
            : Colors.grey[300],
        borderRadius: BorderRadius.circular(10),
      ),
      child: TextField(
        controller: _controllers[index],
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        maxLength: 1,
        style: TextStyle(fontSize: 22, color: Colors.white),
        decoration: InputDecoration(
          counterText: '',
          border: InputBorder.none,
        ),
        onChanged: (value) {
          if (value.isNotEmpty && index < 3) {
            FocusScope.of(context).nextFocus();
          }
          setState(() {});
          _checkCode();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text("Confirmation Code",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              SizedBox(height: 5),
              Text("This information must be accurate to complete your account",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey)),
              SizedBox(height: 20),
              Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.green[100],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.email, color: Colors.black, size: 28),
              ),
              SizedBox(height: 15),
              Text("Check your Email",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
              SizedBox(height: 5),
              Text.rich(
                TextSpan(
                  text: "We sent you a verification code to your Email\n",
                  style: TextStyle(color: Colors.grey),
                  children: [
                    TextSpan(
                      text: "Name@example.com",
                      style: TextStyle(color: Colors.green),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 25),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                    4,
                    (index) => Padding(
                          padding: EdgeInsets.symmetric(horizontal: 5),
                          child: _buildCodeBox(index),
                        )),
              ),
              if (_wrongCode)
                Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Text("Wrong Code, Please Check Again",
                      style: TextStyle(color: Colors.red)),
                ),
              SizedBox(height: 30),
              OutlinedButton(
                onPressed: () {
                  Navigator.pushReplacementNamed(context, widget.previousPage);
                },
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                  side: BorderSide(color: Colors.green),
                  minimumSize: Size(double.infinity, 50),
                ),
                child:
                    Text("Wrong Email", style: TextStyle(color: Colors.green)),
              ),
              SizedBox(height: 12),
              ElevatedButton(
                onPressed: _disableResend ? null : _handleResend,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _disableResend ? Colors.grey[300] : Colors.grey[800],
                  padding: EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                  minimumSize: Size(double.infinity, 50),
                ),
                child: Text("Resend",
                    style: TextStyle(
                        color: _disableResend ? Colors.black : Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

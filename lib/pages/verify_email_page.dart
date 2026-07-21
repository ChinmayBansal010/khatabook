import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import 'main_page.dart';
import 'login_page.dart';

class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({super.key});

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage> {
  final auth = AuthService();
  Timer? _timer;

  bool checking = false;
  bool resendCooldown = false;
  int cooldownSeconds = 30;

  @override
  void initState() {
    super.initState();
    startAutoCheck();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void startAutoCheck() {
    _timer = Timer.periodic(const Duration(seconds: 5), (_) async {
      await FirebaseAuth.instance.currentUser?.reload();
      final user = FirebaseAuth.instance.currentUser;

      if (user != null && user.emailVerified) {
        _timer?.cancel();
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const MainPage()),
          );
        }
      }
    });
  }

  Future<void> resendEmail() async {
    if (resendCooldown) return;

    setState(() {
      resendCooldown = true;
      cooldownSeconds = 30;
    });

    await auth.resendVerification();

    Timer.periodic(const Duration(seconds: 1), (timer) {
      if (cooldownSeconds == 0) {
        timer.cancel();
        if (mounted) setState(() => resendCooldown = false);
      } else {
        if (mounted) setState(() => cooldownSeconds--);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? "";

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.mark_email_unread_rounded,
                  size: 80,
                  color: Colors.orange,
                ),
              ),
              const SizedBox(height: 48),
              const Text(
                "Verify your email",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1A1A1A),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 16),
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: TextStyle(color: Colors.grey[600], fontSize: 16, height: 1.5),
                  children: [
                    const TextSpan(text: "We've sent a verification link to\n"),
                    TextSpan(
                      text: email,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 48),
              ElevatedButton(
                onPressed: resendCooldown ? null : resendEmail,
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: resendCooldown ? Colors.grey[100] : Theme.of(context).primaryColor,
                  foregroundColor: resendCooldown ? Colors.grey[500] : Colors.white,
                ),
                child: Text(
                  resendCooldown
                      ? "Resend in ${cooldownSeconds}s"
                      : "Resend Email",
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () async {
                  setState(() => checking = true);
                  await FirebaseAuth.instance.currentUser?.reload();
                  final verified = FirebaseAuth.instance.currentUser?.emailVerified ?? false;
                  setState(() => checking = false);

                  if (verified && mounted) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const MainPage()),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Email not verified yet"),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  side: BorderSide(color: Colors.grey[200]!),
                ),
                child: checking
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        "I've Verified Manually", 
                        style: TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.bold)
                      ),
              ),
              const SizedBox(height: 40),
              TextButton(
                onPressed: () async {
                  await auth.signOut();
                  if (mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginPage()),
                      (_) => false,
                    );
                  }
                },
                child: const Text(
                  "Use a different email? Log out",
                  style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../../../design_system/theme/app_colors.dart';
import '../../../../design_system/atoms/clay_card.dart';
import '../../../../design_system/atoms/clay_button.dart';
import '../../../../design_system/atoms/clay_input.dart';
import '../../../../core/network/api_client.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  Future<void> _register() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.dio.post('/auth/register', data: {
        'username': _usernameController.text,
        'email': _emailController.text,
        'password': _passwordController.text,
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Registration Successful!'), backgroundColor: AppColors.success),
        );
        context.pop(); // Go back to login
      }
    } on DioException catch (e) {
      if (mounted) {
        final errorMsg = e.response?.data ?? e.message;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Registration Failed: $errorMsg'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.primary),
                    onPressed: () => context.pop(),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryLight.withOpacity(0.3),
                        blurRadius: 30,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Image.asset('assets/icon.png', width: 64, height: 64),
                ).animate().scale(delay: 100.ms, duration: 600.ms, curve: Curves.easeOutBack),
                
                const SizedBox(height: 32),
                
                BaseClayCard(
                  width: double.infinity,
                  child: Column(
                    children: [
                      const Text(
                        'Create Account',
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.textMain),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Join us and boost your productivity',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 40),
                      
                      ClayInput(
                        hintText: 'Username',
                        icon: Icons.person_rounded,
                        controller: _usernameController,
                      ),
                      const SizedBox(height: 20),
                      ClayInput(
                        hintText: 'Email Address',
                        icon: Icons.email_rounded,
                        controller: _emailController,
                      ),
                      const SizedBox(height: 20),
                      ClayInput(
                        controller: _passwordController,
                        hintText: 'Password',
                        icon: Icons.lock_rounded,
                        obscureText: _obscurePassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                            color: AppColors.textMuted,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                      
                      const SizedBox(height: 40),
                      
                      _isLoading 
                        ? const CircularProgressIndicator(color: AppColors.primary)
                        : ClayButton(
                            text: 'Register',
                            onPressed: _register,
                          ),
                      
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () => context.pop(),
                        child: const Text(
                          'Already have an account? Sign In', 
                          style: TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.bold)
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

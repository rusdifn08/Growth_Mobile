import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../../../design_system/theme/app_colors.dart';
import '../../../../design_system/atoms/clay_card.dart';
import '../../../../design_system/atoms/clay_button.dart';
import '../../../../design_system/atoms/clay_input.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/services/local_storage_service.dart';

import '../../../../core/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  Future<void> _login() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    // Offline Hardcoded Accounts Check
    if ((username == 'rusdifn8' && password == '121234aa') ||
        (username == 'risaha15' && password == 'icaca123')) {
      
      await LocalStorageService.remove('auth_token');
      ref.read(authProvider.notifier).setOfflineUser(username);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Offline Login Successful: $username'), backgroundColor: AppColors.success),
        );
        context.go('/home');
      }
      return;
    }

    setState(() => _isLoading = true);
    try {
      final response = await ApiClient.dio.post('/auth/login', data: {
        'username': username,
        'password': password,
      });
      
      final token = response.data['token']?.toString();
      if (token != null && token.isNotEmpty) {
        await LocalStorageService.saveString('auth_token', token);
      }
      final user = User.fromJson(response.data['user']);
      ref.read(authProvider.notifier).setUser(user);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Login Successful!'), backgroundColor: AppColors.success),
        );
        context.go('/home');
      }
    } on DioException catch (e) {
      if (mounted) {
        final errorMsg = e.response?.data ?? e.message;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Login Failed: $errorMsg'), backgroundColor: AppColors.error),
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
                ).animate().scale(delay: 200.ms, duration: 600.ms, curve: Curves.easeOutBack),
                
                const SizedBox(height: 32),
                
                BaseClayCard(
                  width: double.infinity,
                  child: Column(
                    children: [
                      const Text(
                        'Welcome Back',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textMain,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Sign in to sync your productivity data',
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
                            text: 'Sign In',
                            onPressed: _login,
                          ),
                      
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () {
                          context.push('/register');
                        },
                        child: const Text(
                          'Create an account', 
                          style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 300.ms, duration: 600.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

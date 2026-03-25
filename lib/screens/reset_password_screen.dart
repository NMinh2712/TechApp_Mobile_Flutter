import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:project_prm/config/app_env.dart';
import 'package:project_prm/providers/app_providers.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _loading = false;
  bool _codeSent = false;
  bool _codeVerified = false;
  String _infoMessage = '';
  Timer? _blockTimer;
  Duration? _blockRemaining;

  @override
  void dispose() {
    _blockTimer?.cancel();
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshBlockRemaining(AuthProvider authProvider) async {
    final remaining = await authProvider.getPasswordResetBlockRemaining(
      _emailCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _blockRemaining = remaining);

    _blockTimer?.cancel();
    if (remaining != null) {
      _blockTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
        final nextRemaining = await authProvider.getPasswordResetBlockRemaining(
          _emailCtrl.text.trim(),
        );
        if (!mounted) return;
        setState(() => _blockRemaining = nextRemaining);
        if (nextRemaining == null) {
          _blockTimer?.cancel();
        }
      });
    }
  }

  String _formatRemaining(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _sendCode(AuthProvider authProvider) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await authProvider.sendPasswordResetCode(_emailCtrl.text.trim());
      await _refreshBlockRemaining(authProvider);
      if (!mounted) return;
      setState(() {
        _codeSent = true;
        _codeVerified = false;
        _infoMessage = AppEnv.hasResetMailApi
            ? 'Verification code sent. Please check your inbox and spam folder.'
            : 'Verification code sent. Mail API is not configured, so the code is printed to debug output.';
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Verification code sent')));
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _infoMessage = error.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyCode(AuthProvider authProvider) async {
    if (_codeCtrl.text.trim().isEmpty) {
      setState(() => _infoMessage = 'Please enter the verification code');
      return;
    }
    setState(() => _loading = true);
    try {
      await authProvider.verifyPasswordResetCode(
        _emailCtrl.text.trim(),
        _codeCtrl.text.trim(),
      );
      await _refreshBlockRemaining(authProvider);
      if (!mounted) return;
      setState(() {
        _codeVerified = true;
        _infoMessage = 'Code verified. You can now set a new password.';
      });
    } catch (error) {
      await _refreshBlockRemaining(authProvider);
      if (!mounted) return;
      setState(() {
        _codeVerified = false;
        _infoMessage = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitNewPassword(AuthProvider authProvider) async {
    if (!_formKey.currentState!.validate()) return;
    if (!_codeVerified) {
      setState(() => _infoMessage = 'Please verify the code first');
      return;
    }
    setState(() => _loading = true);
    try {
      await authProvider.resetPasswordWithCode(
        _emailCtrl.text.trim(),
        _passwordCtrl.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated successfully')),
      );
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _infoMessage = error.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    return Scaffold(
      appBar: AppBar(title: const Text('Reset Password')),
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              elevation: 6,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Forgot your password?',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Enter your email to receive a verification code, then use it to set a new password.',
                        style: TextStyle(color: Colors.grey[600]),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _emailCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email),
                        ),
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Enter email';
                          }
                          final regex = RegExp(r"^[^@\s]+@[^@\s]+\.[^@\s]+$");
                          if (!regex.hasMatch(v.trim())) {
                            return 'Enter a valid email';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      if (_blockRemaining != null)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Too many wrong attempts. You can request a new code in ${_formatRemaining(_blockRemaining!)}.',
                            style: const TextStyle(
                              color: Colors.orange,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      if (_blockRemaining != null) const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _loading || _blockRemaining != null
                              ? null
                              : () => _sendCode(authProvider),
                          icon: const Icon(Icons.mark_email_read_outlined),
                          label: Text(_codeSent ? 'Resend Code' : 'Send Code'),
                        ),
                      ),
                      if (_codeSent) ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _codeCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Verification Code',
                            prefixIcon: Icon(Icons.verified_user_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _loading
                                ? null
                                : () => _verifyCode(authProvider),
                            icon: const Icon(Icons.check_circle_outline),
                            label: const Text('Verify Code'),
                          ),
                        ),
                      ],
                      if (_codeVerified) ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _passwordCtrl,
                          decoration: const InputDecoration(
                            labelText: 'New Password',
                            prefixIcon: Icon(Icons.lock),
                          ),
                          obscureText: true,
                          validator: (v) {
                            if (!_codeVerified) return null;
                            if (v == null || v.trim().length < 6) {
                              return 'Password at least 6 chars';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _confirmCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Confirm Password',
                            prefixIcon: Icon(Icons.lock),
                          ),
                          obscureText: true,
                          validator: (v) {
                            if (!_codeVerified) return null;
                            if (v != _passwordCtrl.text) {
                              return 'Passwords do not match';
                            }
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 20),
                      _loading
                          ? const CircularProgressIndicator()
                          : ElevatedButton(
                              onPressed: !_codeVerified
                                  ? null
                                  : () => _submitNewPassword(authProvider),
                              child: const Text('Update Password'),
                            ),
                      if (_infoMessage.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          _infoMessage,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _codeVerified ? Colors.green : Colors.red,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Back to login'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

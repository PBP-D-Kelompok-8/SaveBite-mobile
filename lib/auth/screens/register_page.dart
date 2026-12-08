import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:savebite_mobile/auth/session_client.dart';
import 'package:savebite_mobile/theme/savebite_theme.dart';
import 'package:savebite_mobile/widgets/savebite_chrome.dart';

/// Halaman registrasi akun baru SaveBite (`POST /api/v1/auth/register/`),
/// diselaraskan dengan desain Figma (`94:842`).
///
/// Setelah berhasil mendaftar, pengguna otomatis masuk dan halaman ini
/// mengembalikan `true` melalui [Navigator.pop].
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _usernameServerError;
  String? _passwordServerError;
  String? _confirmServerError;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _errorMessage = null;
      _usernameServerError = null;
      _passwordServerError = null;
      _confirmServerError = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final session = context.read<SaveBiteSessionClient>();
    try {
      await session.register(
        username: _usernameController.text.trim(),
        password: _passwordController.text,
        passwordConfirm: _confirmController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Akun ${session.currentUsername ?? _usernameController.text.trim()} berhasil dibuat!',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } on SaveBiteAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _usernameServerError = e.firstErrorFor('username');
        _passwordServerError = e.firstErrorFor('password');
        _confirmServerError = e.firstErrorFor('password_confirm');
        if (_usernameServerError == null &&
            _passwordServerError == null &&
            _confirmServerError == null) {
          _errorMessage = e.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Terjadi kesalahan saat mendaftar. Silakan coba lagi.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Widget _buildHelperText(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        text,
        style: TextStyle(
          color: SaveBiteColors.inkDark.withValues(alpha: 0.7),
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 1.3,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SaveBiteColors.paper,
      body: Column(
        children: [
          const SaveBiteNavbar(activeRoute: 'register'),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 24,
                              ),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Selamat Datang!',
                                      style: TextStyle(
                                        color: SaveBiteColors.inkDark,
                                        fontSize: 36,
                                        fontWeight: FontWeight.w700,
                                        height: 1.12,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Gabung dengan SaveBite.',
                                      style: TextStyle(
                                        color: SaveBiteColors.inkDark
                                            .withValues(alpha: 0.7),
                                        fontSize: 20,
                                        fontWeight: FontWeight.w600,
                                        height: 1.25,
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    if (_errorMessage != null) ...[
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: SaveBiteColors.errorContainer,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: SaveBiteColors.error,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.error_outline_rounded,
                                              color: SaveBiteColors
                                                  .onErrorContainer,
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                _errorMessage!,
                                                style: const TextStyle(
                                                  color: SaveBiteColors
                                                      .onErrorContainer,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                    ],
                                    const Text(
                                      'Username',
                                      style: TextStyle(
                                        color: SaveBiteColors.inkDark,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    TextFormField(
                                      key: const Key('register_username_field'),
                                      controller: _usernameController,
                                      enabled: !_isSubmitting,
                                      textInputAction: TextInputAction.next,
                                      autofillHints: const [
                                        AutofillHints.newUsername,
                                      ],
                                      style: const TextStyle(
                                        color: SaveBiteColors.inkDark,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      onChanged: (_) {
                                        if (_usernameServerError != null) {
                                          setState(
                                            () => _usernameServerError = null,
                                          );
                                        }
                                      },
                                      decoration: SaveBiteTheme.inputDecoration(
                                        hintText: 'Username',
                                        errorText: _usernameServerError,
                                      ),
                                      validator: (value) {
                                        if (value == null ||
                                            value.trim().isEmpty) {
                                          return 'Username wajib diisi.';
                                        }
                                        return null;
                                      },
                                    ),
                                    _buildHelperText(
                                      '150 characters or fewer. Letters, digits and @/./+/-/_ only.',
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'Password',
                                      style: TextStyle(
                                        color: SaveBiteColors.inkDark,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    TextFormField(
                                      key: const Key('register_password_field'),
                                      controller: _passwordController,
                                      enabled: !_isSubmitting,
                                      obscureText: _obscurePassword,
                                      textInputAction: TextInputAction.next,
                                      autofillHints: const [
                                        AutofillHints.newPassword,
                                      ],
                                      style: const TextStyle(
                                        color: SaveBiteColors.inkDark,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      onChanged: (_) {
                                        if (_passwordServerError != null) {
                                          setState(
                                            () => _passwordServerError = null,
                                          );
                                        }
                                      },
                                      decoration: SaveBiteTheme.inputDecoration(
                                        hintText: 'Password',
                                        errorText: _passwordServerError,
                                        suffixIcon: IconButton(
                                          tooltip: _obscurePassword
                                              ? 'Tampilkan password'
                                              : 'Sembunyikan password',
                                          icon: Icon(
                                            _obscurePassword
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                            color: SaveBiteColors.inkDark
                                                .withValues(alpha: 0.7),
                                          ),
                                          onPressed: () {
                                            setState(() {
                                              _obscurePassword =
                                                  !_obscurePassword;
                                            });
                                          },
                                        ),
                                      ),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Password wajib diisi.';
                                        }
                                        if (value.length < 8) {
                                          return 'Password minimal 8 karakter.';
                                        }
                                        return null;
                                      },
                                    ),
                                    _buildHelperText(
                                      'Your password must contain at least 8 characters.',
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'Password Confirmation',
                                      style: TextStyle(
                                        color: SaveBiteColors.inkDark,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    TextFormField(
                                      key: const Key('register_confirm_field'),
                                      controller: _confirmController,
                                      enabled: !_isSubmitting,
                                      obscureText: _obscureConfirm,
                                      textInputAction: TextInputAction.done,
                                      style: const TextStyle(
                                        color: SaveBiteColors.inkDark,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      onChanged: (_) {
                                        if (_confirmServerError != null) {
                                          setState(
                                            () => _confirmServerError = null,
                                          );
                                        }
                                      },
                                      onFieldSubmitted: (_) {
                                        if (!_isSubmitting) {
                                          _submit();
                                        }
                                      },
                                      decoration: SaveBiteTheme.inputDecoration(
                                        hintText: 'Password Confirmation',
                                        errorText: _confirmServerError,
                                        suffixIcon: IconButton(
                                          tooltip: _obscureConfirm
                                              ? 'Tampilkan konfirmasi password'
                                              : 'Sembunyikan konfirmasi password',
                                          icon: Icon(
                                            _obscureConfirm
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                            color: SaveBiteColors.inkDark
                                                .withValues(alpha: 0.7),
                                          ),
                                          onPressed: () {
                                            setState(() {
                                              _obscureConfirm =
                                                  !_obscureConfirm;
                                            });
                                          },
                                        ),
                                      ),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Konfirmasi password wajib diisi.';
                                        }
                                        if (value != _passwordController.text) {
                                          return 'Konfirmasi password tidak cocok.';
                                        }
                                        return null;
                                      },
                                    ),
                                    _buildHelperText(
                                      'Enter the same password as before, for verification.',
                                    ),
                                    const SizedBox(height: 24),
                                    SaveBiteGradientButton(
                                      key: const Key('register_submit_button'),
                                      label: 'Daftar',
                                      borderRadius: 12,
                                      fontSize: 16,
                                      isLoading: _isSubmitting,
                                      onPressed: _isSubmitting ? null : _submit,
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        const Text(
                                          'Sudah punya akun? ',
                                          style: TextStyle(
                                            color: SaveBiteColors.inkDark,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        InkWell(
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                          onTap: _isSubmitting
                                              ? null
                                              : () =>
                                                    Navigator.of(context)
                                                        .pop(false),
                                          child: const Padding(
                                            padding: EdgeInsets.symmetric(
                                              vertical: 2,
                                            ),
                                            child: Text(
                                              'Login',
                                              style: TextStyle(
                                                color: SaveBiteColors.line,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SaveBiteFooter(),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

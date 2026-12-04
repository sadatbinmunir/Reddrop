import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/localization/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/blood_compatibility.dart';
import '../models/user_model.dart';
import '../providers/app_state.dart';
import '../services/firebase_service.dart';
import 'main_navigation_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isSignUp = false;
  AccountRole _selectedRole = AccountRole.user;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  // Blood Bank specific fields
  final _facilityNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _licenseController = TextEditingController();

  String _selectedBloodGroup = 'O+';
  bool _showOnMapAsDonor = true;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _facilityNameController.dispose();
    _addressController.dispose();
    _licenseController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final appState = Provider.of<AppState>(context, listen: false);
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (FirebaseService.isAvailable) {
      if (email.isEmpty || !email.contains('@')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid email address.'),
            backgroundColor: AppTheme.primaryRed,
          ),
        );
        return;
      }
      if (password.length < 6) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password must be at least 6 characters.'),
            backgroundColor: AppTheme.primaryRed,
          ),
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);

    String? errorMsg;
    if (_isSignUp) {
      if (_selectedRole == AccountRole.user) {
        errorMsg = await appState.registerUserWithFirebase(
          name: _nameController.text.trim(),
          email: email,
          password: password,
          phone: _phoneController.text.trim(),
          bloodGroup: _selectedBloodGroup,
          showOnMapAlways: _showOnMapAsDonor,
        );
      } else {
        errorMsg = await appState.registerBloodBankWithFirebase(
          facilityName: _facilityNameController.text.trim(),
          email: email,
          password: password,
          phone: _phoneController.text.trim(),
          address: _addressController.text.trim(),
          licenseId: _licenseController.text.trim(),
        );
      }
    } else {
      errorMsg = await appState.signInWithFirebase(
        email: email,
        password: password,
        selectedRole: _selectedRole,
      );
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (errorMsg != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMsg),
          backgroundColor: AppTheme.primaryRed,
        ),
      );
      return;
    }

    if (_isSignUp && FirebaseService.isAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verification email sent! Check your inbox to verify your address.'),
          backgroundColor: AppTheme.charcoal,
        ),
      );
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
    );
  }

  Future<void> _showForgotPasswordDialog() async {
    final resetController = TextEditingController(text: _emailController.text.trim());
    final appState = Provider.of<AppState>(context, listen: false);

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Row(
          children: [
            Icon(Icons.lock_reset, color: AppTheme.primaryRed),
            SizedBox(width: 8),
            Text('Reset Password', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your registered email address and we will send you a password reset link.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: resetController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Email Address',
                prefixIcon: const Icon(Icons.mail_outline),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final targetEmail = resetController.text.trim();
              if (targetEmail.isEmpty || !targetEmail.contains('@')) return;
              final err = await appState.sendPasswordReset(targetEmail);
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    err ?? 'Password reset link sent to $targetEmail',
                  ),
                  backgroundColor: err != null ? AppTheme.primaryRed : Colors.green.shade700,
                ),
              );
            },
            child: const Text('Send Reset Link'),
          ),
        ],
      ),
    );
    resetController.dispose();
  }

  void _demoLogin(AccountRole role) {
    final appState = Provider.of<AppState>(context, listen: false);
    appState.signInWithRole(email: '', role: role);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
    );
  }

  Future<void> _enterEmergencyOneTimeAccess() async {
    setState(() => _isSubmitting = true);
    final appState = Provider.of<AppState>(context, listen: false);
    await appState.enterEmergencyOneTimeMode();
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final bn = appState.isBangla;
    final isBloodBank = _selectedRole == AccountRole.bloodBank;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: AppStrings.buildLanguagePill(context, appState),
              ),
              const SizedBox(height: 8),
              // Brand logo header as seen in video (RedDrop)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/logo.jpg',
                    height: 52,
                    errorBuilder: (context, error, stackTrace) {
                      return Row(
                        children: const [
                          Text(
                            'Red',
                            style: TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.primaryRed,
                            ),
                          ),
                          Text(
                            'Drop',
                            style: TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.charcoal,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 26),

              // Sign In / Register Card
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.red.shade100, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryRed.withValues(alpha: 0.06),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isSignUp
                          ? AppStrings.tr(bn, 'Create Account', 'অ্যাকাউন্ট তৈরি করুন')
                          : AppStrings.tr(bn, 'Sign In', 'সাইন ইন'),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.charcoal,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isSignUp
                          ? AppStrings.tr(bn, 'Choose how you want to register on RedDrop', 'RedDrop-এ নিবন্ধনের ধরন বেছে নিন')
                          : AppStrings.tr(bn, 'Select your portal to sign in to RedDrop', 'সাইন ইন করতে আপনার পোর্টাল নির্বাচন করুন'),
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // DUAL ACCOUNT TYPE SELECTOR: USER vs BLOOD BANK
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _selectedRole = AccountRole.user),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(vertical: 11),
                                decoration: BoxDecoration(
                                  color: !isBloodBank ? AppTheme.primaryRed : Colors.transparent,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.person,
                                      size: 16,
                                      color: !isBloodBank ? Colors.white : AppTheme.charcoal,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _isSignUp
                                          ? AppStrings.tr(bn, 'Register as User', 'সাধারণ ব্যবহারকারী')
                                          : AppStrings.tr(bn, 'User Portal', 'ব্যবহারকারী'),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: !isBloodBank ? Colors.white : AppTheme.charcoal,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _selectedRole = AccountRole.bloodBank),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(vertical: 11),
                                decoration: BoxDecoration(
                                  color: isBloodBank ? AppTheme.charcoal : Colors.transparent,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.local_hospital,
                                      size: 16,
                                      color: isBloodBank ? Colors.white : AppTheme.charcoal,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _isSignUp
                                          ? AppStrings.tr(bn, 'Register as Bank', 'ব্লাড ব্যাংক')
                                          : AppStrings.tr(bn, 'Blood Bank', 'ব্লাড ব্যাংক'),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: isBloodBank ? Colors.white : AppTheme.charcoal,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ROLE-SPECIFIC REGISTRATION FIELDS
                    if (_isSignUp && !isBloodBank) ...[
                      const Text('Full Name', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          hintText: 'Enter your full name',
                          prefixIcon: Icon(Icons.person_outline, size: 20),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text('Mobile Contact Number', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          hintText: '+880 1711-000000',
                          prefixIcon: Icon(Icons.phone_outlined, size: 20),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    if (_isSignUp && isBloodBank) ...[
                      const Text('Blood Bank / Hospital Name', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _facilityNameController,
                        decoration: const InputDecoration(
                          hintText: 'Central Red Cross Blood Bank',
                          prefixIcon: Icon(Icons.local_hospital_outlined, size: 20),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text('Emergency Hotline Number', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          hintText: '+880 1711-900111',
                          prefixIcon: Icon(Icons.phone_in_talk_outlined, size: 20),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text('Facility Address', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _addressController,
                        decoration: const InputDecoration(
                          hintText: '450 Healthcare Blvd, Dhaka',
                          prefixIcon: Icon(Icons.location_on_outlined, size: 20),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text('Official License / Reg ID', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _licenseController,
                        decoration: const InputDecoration(
                          hintText: 'DGHS-BB-2026-8841',
                          prefixIcon: Icon(Icons.verified_outlined, size: 20),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    Text(
                      isBloodBank ? 'Official Facility Email' : 'Email',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        hintText: isBloodBank ? 'bank@hospital.org' : 'you@example.com',
                        prefixIcon: const Icon(Icons.mail_outline, size: 20),
                      ),
                    ),
                    const SizedBox(height: 14),

                    const Text(
                      'Password',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        hintText: '••••••••',
                        prefixIcon: Icon(Icons.lock_outline, size: 20),
                      ),
                    ),
                    if (!_isSignUp)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _showForgotPasswordDialog,
                          child: Text(
                            AppStrings.tr(bn, 'Forgot Password?', 'পাসওয়ার্ড ভুলে গেছেন?'),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryRed,
                            ),
                          ),
                        ),
                      ),

                    if (_isSignUp && !isBloodBank) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Your Blood Group',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: BloodCompatibility.bloodGroups.map((bg) {
                          final isSelected = _selectedBloodGroup == bg;
                          return ChoiceChip(
                            label: Text(bg),
                            selected: isSelected,
                            selectedColor: AppTheme.primaryRed,
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : AppTheme.charcoal,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                            backgroundColor: Colors.grey.shade100,
                            side: BorderSide.none,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            onSelected: (val) {
                              setState(() => _selectedBloodGroup = bg);
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      Material(
                        color: Colors.transparent,
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Show me on map as live donor',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text(
                            'Broadcast your blood group & contact info to nearby seekers',
                            style: TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                          activeThumbColor: AppTheme.primaryRed,
                          value: _showOnMapAsDonor,
                          onChanged: (val) {
                            setState(() => _showOnMapAsDonor = val);
                          },
                        ),
                      ),
                    ],

                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isBloodBank ? AppTheme.charcoal : AppTheme.primaryRed,
                        ),
                        onPressed: _isSubmitting ? null : _handleSubmit,
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : Text(
                                _isSignUp
                                    ? (isBloodBank
                                        ? AppStrings.tr(bn, 'Register Blood Bank', 'ব্লাড ব্যাংক নিবন্ধন')
                                        : AppStrings.tr(bn, 'Register as User', 'ব্যবহারকারী নিবন্ধন'))
                                    : (isBloodBank
                                        ? AppStrings.tr(bn, 'Sign In to Blood Bank', 'ব্লাড ব্যাংকে সাইন ইন')
                                        : AppStrings.tr(bn, 'Sign In as User', 'ব্যবহারকারী সাইন ইন')),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _isSignUp
                              ? AppStrings.tr(bn, 'Already have an account?', 'ইতিমধ্যে অ্যাকাউন্ট আছে?')
                              : AppStrings.tr(bn, "Don't have an account?", 'অ্যাকাউন্ট নেই?'),
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() => _isSignUp = !_isSignUp);
                          },
                          child: Text(
                            _isSignUp
                                ? AppStrings.tr(bn, 'Sign In', 'সাইন ইন')
                                : AppStrings.tr(bn, 'Create Account', 'অ্যাকাউন্ট খুলুন'),
                            style: const TextStyle(
                              color: AppTheme.primaryRed,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.codeRedEmergency,
                    side: const BorderSide(color: AppTheme.codeRedEmergency, width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _isSubmitting ? null : _enterEmergencyOneTimeAccess,
                  icon: const Icon(Icons.emergency_outlined, size: 20),
                  label: Text(
                    AppStrings.tr(
                      bn,
                      'Emergency One-Time Access (No Signup)',
                      'জরুরি এককালীন প্রবেশ (নিবন্ধন ছাড়া)',
                    ),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              // Fast Dual Demo Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: () => _demoLogin(AccountRole.user),
                    icon: const Icon(Icons.person_outline, size: 16, color: AppTheme.primaryRed),
                    label: Text(
                      AppStrings.tr(bn, 'Demo as User', 'ডেমো ব্যবহারকারী'),
                      style: const TextStyle(color: AppTheme.primaryRed, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
                  const Text('•', style: TextStyle(color: Colors.grey)),
                  TextButton.icon(
                    onPressed: () => _demoLogin(AccountRole.bloodBank),
                    icon: const Icon(Icons.local_hospital_outlined, size: 16, color: AppTheme.charcoal),
                    label: Text(
                      AppStrings.tr(bn, 'Demo as Blood Bank', 'ডেমো ব্লাড ব্যাংক'),
                      style: const TextStyle(color: AppTheme.charcoal, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

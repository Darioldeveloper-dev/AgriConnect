import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../application/notifiers/auth_notifier.dart';
import '../../../application/providers/app_providers.dart';
import '../../../core/constants/kenya_counties.dart';
import '../../../core/utils/validators.dart';
import '../../../core/utils/phone_utils.dart';
import '../../../domain/entities/user.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  double _passwordStrength = 0.0;
  bool _agreedToTerms = false;
  bool _hasAttemptedSubmit = false; // Track if user has tried to submit
  
  UserRole _selectedRole = UserRole.buyer;
  String? _selectedCounty;

  double _calculatePasswordStrength(String password) {
    if (password.length < 6) return 0.0;
    if (password.length < 8) return 0.33;
    
    int strength = 0;
    if (password.length >= 8) strength++;
    if (password.contains(RegExp(r'[0-9]'))) strength++;
    if (password.contains(RegExp(r'[A-Z]'))) strength++;
    if (password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) strength++;
    
    return strength / 4;
  }

  Color _getPasswordColor(double strength) {
    if (strength < 0.33) return Colors.red;
    if (strength < 0.66) return Colors.orange;
    return Colors.green;
  }

  String _getPasswordStrengthText(double strength) {
    if (strength < 0.33) return 'Weak';
    if (strength < 0.66) return 'Medium';
    return 'Strong';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    // Mark that user has attempted to submit
    if (!_hasAttemptedSubmit) {
      setState(() {
        _hasAttemptedSubmit = true;
      });
    }
    
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCounty == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your county')),
      );
      return;
    }

    HapticFeedback.mediumImpact();

    try {
      // Normalize phone number to E.164 format using PhoneUtils
      String? normalizedPhone;
      final phoneText = _phoneController.text.trim();
      if (phoneText.isNotEmpty) {
        // Add +254 prefix for normalization if just 9 digits
        final phoneWithPrefix = phoneText.startsWith('254') || phoneText.startsWith('+') 
            ? phoneText 
            : '+254$phoneText';
        normalizedPhone = PhoneUtils.normalize(phoneWithPrefix);
      }

      await ref.read(authNotifierProvider).signUp(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            name: _nameController.text.trim(),
            role: _selectedRole,
            locationCounty: _selectedCounty!,
            phone: normalizedPhone,
          );
      
      if (mounted) {
        // Show success message with email verification info
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            icon: const Icon(
              Icons.check_circle,
              color: Colors.green,
              size: 60,
            ),
            title: const Text(
              'Account Created Successfully! 🎉',
              textAlign: TextAlign.center,
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome to AgriConnect, ${_nameController.text.trim()}!',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),
                // Email verification notice
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.email, color: Colors.blue.shade700, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Email Verification',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.blue.shade900,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'We\'ve sent a verification link to:',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.blue.shade800,
                              ),
                            ),
                            Text(
                              _emailController.text.trim(),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.blue.shade900,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'You can start using AgriConnect now. Verify your email later to secure your account.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Quick start guide
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _selectedRole == UserRole.farmer 
                              ? Icons.agriculture 
                              : Icons.shopping_cart,
                            size: 16,
                            color: Colors.green.shade700,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _selectedRole == UserRole.farmer 
                              ? 'Quick Start for Farmers'
                              : 'Quick Start for Buyers',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: Colors.green.shade900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_selectedRole == UserRole.farmer) ...[
                        _buildCompactTip('Create your first listing'),
                        _buildCompactTip('Add photos and prices'),
                        _buildCompactTip('Respond to buyer messages'),
                      ] else ...[
                        _buildCompactTip('Browse available crops'),
                        _buildCompactTip('Save your favorites'),
                        _buildCompactTip('Contact farmers directly'),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  // Navigate to email app would be nice but not cross-platform
                  context.go('/splash');
                },
                child: const Text('I\'ll verify later'),
              ),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  context.go('/splash');
                },
                icon: const Icon(Icons.rocket_launch),
                label: const Text('Get Started'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        // Extract clean error message
        String errorMessage = e.toString();
        if (errorMessage.startsWith('Exception: ')) {
          errorMessage = errorMessage.substring(11);
        }
        
        // Check if it's a duplicate email error
        if (errorMessage.contains('duplicate key') || 
            errorMessage.contains('profiles_email_key') ||
            errorMessage.contains('23505')) {
          _showEmailExistsDialog();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 10),
              action: SnackBarAction(
                label: 'Retry',
                textColor: Colors.white,
                onPressed: _handleRegister,
              ),
            ),
          );
        }
      }
    }
  }

  void _showEmailExistsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Email Already Registered'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This email is already registered but may not be verified yet.',
            ),
            const SizedBox(height: 16),
            const Text(
              'You can:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('• Check your email for the verification link'),
            const Text('• Request a new verification email'),
            const Text('• Try logging in if already verified'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.go('/login');
            },
            child: const Text('Go to Login'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              await _resendVerificationEmail();
            },
            child: const Text('Resend Verification'),
          ),
        ],
      ),
    );
  }

  Future<void> _resendVerificationEmail() async {
    try {
      await ref.read(authNotifierProvider).signUp(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            name: _nameController.text.trim(),
            role: _selectedRole,
            locationCounty: _selectedCounty!,
            phone: _phoneController.text.trim().isNotEmpty 
                ? '+254${_phoneController.text.trim()}' 
                : null,
          );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Verification email sent! Please check your inbox.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to resend: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(loadingProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/login'),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            autovalidateMode: _hasAttemptedSubmit 
                ? AutovalidateMode.onUserInteraction 
                : AutovalidateMode.disabled,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create Account',
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Join AgriConnect today',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 32),
                
                // Name
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person),
                  ),
                  validator: Validators.name,
                ),
                const SizedBox(height: 16),
                
                // Email
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                ),
                const SizedBox(height: 16),
                
                // Phone
                TextFormField(
                  controller: _phoneController,
                  decoration: InputDecoration(
                    labelText: _selectedRole == UserRole.farmer
                        ? 'Phone Number*'
                        : 'Phone Number (Optional)',
                    prefixIcon: const Icon(Icons.phone),
                    prefixText: '+254 ',
                    hintText: '712345678',
                    helperText: _selectedRole == UserRole.farmer
                        ? 'Required for buyers to contact you'
                        : 'Enter 9 digits after +254',
                    helperMaxLines: 2,
                  ),
                  keyboardType: TextInputType.phone,
                  onChanged: (value) {
                    // Auto-clean if user pastes full number with country code
                    if (value.startsWith('254') && value.length > 9) {
                      _phoneController.text = value.substring(3);
                      _phoneController.selection = TextSelection.fromPosition(
                        TextPosition(offset: _phoneController.text.length),
                      );
                    } else if (value.startsWith('0') && value.length > 1) {
                      // Remove leading 0 if present (0712 → 712)
                      _phoneController.text = value.substring(1);
                      _phoneController.selection = TextSelection.fromPosition(
                        TextPosition(offset: _phoneController.text.length),
                      );
                    }
                  },
                  validator: (value) {
                    // Phone is required for farmers
                    if (_selectedRole == UserRole.farmer) {
                      if (value == null || value.isEmpty) {
                        return 'Phone required for farmers';
                      }
                    }
                    // Validate format if provided
                    if (value != null && value.isNotEmpty) {
                      if (value.length != 9) {
                        return 'Enter exactly 9 digits';
                      }
                      if (!value.startsWith('7') && !value.startsWith('1')) {
                        return 'Must start with 7 or 1';
                      }
                      if (!RegExp(r'^[0-9]+$').hasMatch(value)) {
                        return 'Only digits allowed';
                      }
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                
                // County dropdown
                DropdownButtonFormField<String>(
                  value: _selectedCounty,
                  decoration: const InputDecoration(
                    labelText: 'County',
                    prefixIcon: Icon(Icons.location_on),
                  ),
                  items: KenyaCounties.all.map((county) {
                    return DropdownMenuItem(
                      value: county,
                      child: Text(county),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCounty = value;
                    });
                  },
                  validator: (value) {
                    if (value == null) {
                      return 'Please select your county';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                
                // Role selection
                Text(
                  'I am a:',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                
                // Buyer option
                RadioListTile<UserRole>(
                  title: const Text('🛒 Buyer'),
                  subtitle: const Text('Browse and purchase crops from farmers'),
                  value: UserRole.buyer,
                  groupValue: _selectedRole,
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedRole = value;
                      });
                    }
                  },
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(
                      color: _selectedRole == UserRole.buyer
                          ? Theme.of(context).colorScheme.primary
                          : Colors.grey[300]!,
                      width: 2,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                
                // Farmer option
                RadioListTile<UserRole>(
                  title: const Text('🌾 Farmer'),
                  subtitle: const Text('List your crops and connect with buyers'),
                  value: UserRole.farmer,
                  groupValue: _selectedRole,
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedRole = value;
                      });
                    }
                  },
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(
                      color: _selectedRole == UserRole.farmer
                          ? Theme.of(context).colorScheme.primary
                          : Colors.grey[300]!,
                      width: 2,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                
                // Info box
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue[200]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 18, color: Colors.blue[700]),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'You can change your role later in Settings',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blue[900],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                
                // Password
                TextFormField(
                  controller: _passwordController,
                  onChanged: (value) {
                    setState(() {
                      _passwordStrength = _calculatePasswordStrength(value);
                    });
                  },
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ),
                  obscureText: _obscurePassword,
                  validator: Validators.password,
                ),
                if (_passwordController.text.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: LinearProgressIndicator(
                          value: _passwordStrength,
                          backgroundColor: Colors.grey[300],
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _getPasswordColor(_passwordStrength),
                          ),
                          minHeight: 4,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _getPasswordStrengthText(_passwordStrength),
                        style: TextStyle(
                          color: _getPasswordColor(_passwordStrength),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Use 8+ characters with numbers, uppercase & symbols',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                
                // Terms & Conditions Checkbox
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: _agreedToTerms,
                      onChanged: (value) {
                        setState(() => _agreedToTerms = value ?? false);
                      },
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: GestureDetector(
                          onTap: () {
                            setState(() => _agreedToTerms = !_agreedToTerms);
                          },
                          child: Wrap(
                            children: [
                              const Text(
                                'I agree to the ',
                                style: TextStyle(fontSize: 13),
                              ),
                              GestureDetector(
                                onTap: () => _showTermsDialog(context),
                                child: Text(
                                  'Terms of Service',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                              const Text(
                                ' and ',
                                style: TextStyle(fontSize: 13),
                              ),
                              GestureDetector(
                                onTap: () => _showPrivacyDialog(context),
                                child: Text(
                                  'Privacy Policy',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Register button
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: (!_agreedToTerms || isLoading) ? null : _handleRegister,
                    child: isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Create Account'),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Privacy Policy & Terms
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    const Text(
                      'By registering, you agree to our ',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    InkWell(
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: Row(
                              children: [
                                Icon(Icons.description, 
                                  color: Theme.of(context).colorScheme.primary),
                                const SizedBox(width: 12),
                                const Text('Terms of Service'),
                              ],
                            ),
                            content: const SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'By using AgriConnect, you agree to:',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  SizedBox(height: 12),
                                  Text('1. Account Responsibility'),
                                  Text('   • Provide accurate information', 
                                    style: TextStyle(fontSize: 13)),
                                  Text('   • Keep your password secure', 
                                    style: TextStyle(fontSize: 13)),
                                  SizedBox(height: 8),
                                  Text('2. Listing Standards'),
                                  Text('   • Be honest about crop quality and quantity', 
                                    style: TextStyle(fontSize: 13)),
                                  Text('   • Update listings when sold/unavailable', 
                                    style: TextStyle(fontSize: 13)),
                                  SizedBox(height: 8),
                                  Text('3. Transaction Guidelines'),
                                  Text('   • Direct transactions between buyer and seller', 
                                    style: TextStyle(fontSize: 13)),
                                  Text('   • AgriConnect does not handle payments', 
                                    style: TextStyle(fontSize: 13)),
                                  Text('   • Meet in safe, public locations', 
                                    style: TextStyle(fontSize: 13)),
                                  SizedBox(height: 8),
                                  Text('4. Prohibited Activities'),
                                  Text('   • Fraudulent listings or scams', 
                                    style: TextStyle(fontSize: 13)),
                                  Text('   • Harassment or abusive behavior', 
                                    style: TextStyle(fontSize: 13)),
                                  Text('   • Misuse of platform features', 
                                    style: TextStyle(fontSize: 13)),
                                  SizedBox(height: 12),
                                  Text(
                                    'For complete terms: agriconnect.co.ke/terms',
                                    style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                                  ),
                                ],
                              ),
                            ),
                            actions: [
                              FilledButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('I Understand'),
                              ),
                            ],
                          ),
                        );
                      },
                      child: const Text(
                        'Terms of Service',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blue,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                    const Text(
                      ' and ',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    InkWell(
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: Row(
                              children: [
                                Icon(Icons.privacy_tip, 
                                  color: Theme.of(context).colorScheme.primary),
                                const SizedBox(width: 12),
                                const Text('Privacy Policy'),
                              ],
                            ),
                            content: const SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Your Privacy Matters',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  SizedBox(height: 12),
                                  Text('What We Collect:'),
                                  Text('   • Name, email, phone number', 
                                    style: TextStyle(fontSize: 13)),
                                  Text('   • Location (county/subcounty)', 
                                    style: TextStyle(fontSize: 13)),
                                  Text('   • Crop listings and product images', 
                                    style: TextStyle(fontSize: 13)),
                                  Text('   • Communication messages', 
                                    style: TextStyle(fontSize: 13)),
                                  SizedBox(height: 8),
                                  Text('How We Use It:'),
                                  Text('   • Connect buyers with farmers', 
                                    style: TextStyle(fontSize: 13)),
                                  Text('   • Display your listings to relevant users', 
                                    style: TextStyle(fontSize: 13)),
                                  Text('   • Improve marketplace features', 
                                    style: TextStyle(fontSize: 13)),
                                  Text('   • Provide customer support', 
                                    style: TextStyle(fontSize: 13)),
                                  SizedBox(height: 8),
                                  Text('Your Rights:'),
                                  Text('   • Update your information anytime', 
                                    style: TextStyle(fontSize: 13)),
                                  Text('   • Delete your account and data', 
                                    style: TextStyle(fontSize: 13)),
                                  Text('   • Control who sees your phone number', 
                                    style: TextStyle(fontSize: 13)),
                                  SizedBox(height: 12),
                                  Text(
                                    '✓ We never sell your data',
                                    style: TextStyle(
                                      fontSize: 13, 
                                      color: Colors.green,
                                      fontWeight: FontWeight.w600
                                    ),
                                  ),
                                  Text(
                                    '✓ Your data is encrypted and secure',
                                    style: TextStyle(
                                      fontSize: 13, 
                                      color: Colors.green,
                                      fontWeight: FontWeight.w600
                                    ),
                                  ),
                                  SizedBox(height: 12),
                                  Text(
                                    'Full policy: agriconnect.co.ke/privacy',
                                    style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                                  ),
                                ],
                              ),
                            ),
                            actions: [
                              FilledButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('I Understand'),
                              ),
                            ],
                          ),
                        );
                      },
                      child: const Text(
                        'Privacy Policy',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blue,
                          decoration: TextDecoration.underline,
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
    );
  }

  Widget _buildWelcomeTip(String emoji, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactTip(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.check_circle,
            size: 14,
            color: Colors.green.shade700,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  void _showTermsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.description, 
              color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            const Text('Terms of Service'),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome to AgriConnect',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 12),
              Text('By using our platform, you agree to:', 
                style: TextStyle(fontWeight: FontWeight.w600)),
              SizedBox(height: 8),
              Text('User Responsibilities:', 
                style: TextStyle(fontWeight: FontWeight.w600)),
              Text('   • Provide accurate information about crops', 
                style: TextStyle(fontSize: 13)),
              Text('   • Communicate honestly with buyers/farmers', 
                style: TextStyle(fontSize: 13)),
              Text('   • Respect other users', 
                style: TextStyle(fontSize: 13)),
              Text('   • Only list crops you own or have rights to sell', 
                style: TextStyle(fontSize: 13)),
              SizedBox(height: 8),
              Text('Prohibited Activities:', 
                style: TextStyle(fontWeight: FontWeight.w600)),
              Text('   • Posting fake or misleading listings', 
                style: TextStyle(fontSize: 13)),
              Text('   • Harassment or abusive behavior', 
                style: TextStyle(fontSize: 13)),
              Text('   • Price manipulation or fraud', 
                style: TextStyle(fontSize: 13)),
              Text('   • Spamming or unsolicited messages', 
                style: TextStyle(fontSize: 13)),
              SizedBox(height: 8),
              Text('Platform Rights:', 
                style: TextStyle(fontWeight: FontWeight.w600)),
              Text('   • Remove listings that violate guidelines', 
                style: TextStyle(fontSize: 13)),
              Text('   • Suspend accounts for policy violations', 
                style: TextStyle(fontSize: 13)),
              Text('   • Modify features to improve service', 
                style: TextStyle(fontSize: 13)),
              SizedBox(height: 8),
              Text('Disclaimer:', 
                style: TextStyle(fontWeight: FontWeight.w600)),
              Text(
                'AgriConnect is a marketplace platform. We connect buyers and farmers but are not responsible for the quality, safety, or delivery of products. All transactions are between users.',
                style: TextStyle(fontSize: 13),
              ),
              SizedBox(height: 12),
              Text(
                'Full terms: agriconnect.co.ke/terms',
                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('I Understand'),
          ),
        ],
      ),
    );
  }

  void _showPrivacyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.privacy_tip, 
              color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            const Text('Privacy Policy'),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your Privacy Matters',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12),
              Text('What We Collect:'),
              Text('   • Name, email, phone number', 
                style: TextStyle(fontSize: 13)),
              Text('   • Location (county/subcounty)', 
                style: TextStyle(fontSize: 13)),
              Text('   • Crop listings and product images', 
                style: TextStyle(fontSize: 13)),
              Text('   • Communication messages', 
                style: TextStyle(fontSize: 13)),
              SizedBox(height: 8),
              Text('How We Use It:'),
              Text('   • Connect buyers with farmers', 
                style: TextStyle(fontSize: 13)),
              Text('   • Display your listings to relevant users', 
                style: TextStyle(fontSize: 13)),
              Text('   • Improve marketplace features', 
                style: TextStyle(fontSize: 13)),
              Text('   • Provide customer support', 
                style: TextStyle(fontSize: 13)),
              SizedBox(height: 8),
              Text('Your Rights:'),
              Text('   • Update your information anytime', 
                style: TextStyle(fontSize: 13)),
              Text('   • Delete your account and data', 
                style: TextStyle(fontSize: 13)),
              Text('   • Control who sees your phone number', 
                style: TextStyle(fontSize: 13)),
              SizedBox(height: 12),
              Text(
                '✓ We never sell your data',
                style: TextStyle(
                  fontSize: 13, 
                  color: Colors.green,
                  fontWeight: FontWeight.w600
                ),
              ),
              Text(
                '✓ Your data is encrypted and secure',
                style: TextStyle(
                  fontSize: 13, 
                  color: Colors.green,
                  fontWeight: FontWeight.w600
                ),
              ),
              SizedBox(height: 12),
              Text(
                'Full policy: agriconnect.co.ke/privacy',
                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('I Understand'),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../application/providers/app_providers.dart';
import '../../../application/notifiers/auth_notifier.dart';
import '../../../infrastructure/services/storage_service.dart';
import '../../../core/constants/kenya_counties.dart';
import '../../../core/utils/phone_utils.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _bioController = TextEditingController();

  String? _selectedCounty;
  String? _selectedSubcounty;
  XFile? _selectedImage;
  bool _isUploading = false;
  String? _originalEmail;

  @override
  void initState() {
    super.initState();
    // Pre-fill with current user data
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userAsync = ref.read(currentUserProvider);
      final user = userAsync.value;
      if (user != null) {
        setState(() {
          _nameController.text = user.name;
          _emailController.text = user.email;
          _originalEmail = user.email;
          _phoneController.text = user.phone ?? '';
          _bioController.text = user.bio ?? '';
          _selectedCounty = user.locationCounty;
          _selectedSubcounty = user.locationSubcounty;
        });
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
    );

    if (image != null) {
      setState(() {
        _selectedImage = image;
      });
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final userAsync = ref.read(currentUserProvider);
    final user = userAsync.value;
    if (user == null) return;

    setState(() {
      _isUploading = true;
    });

    try {
      String? avatarUrl = user.avatarUrl;

      // Upload new avatar if selected
      if (_selectedImage != null) {
        avatarUrl = await StorageService.uploadProfileImage(
          userId: user.id,
          image: _selectedImage!,
        );
      }

      // Update email if changed
      final newEmail = _emailController.text.trim();
      if (newEmail != _originalEmail) {
        await ref.read(authNotifierProvider).updateEmail(email: newEmail);
      }

      // Normalize phone to E.164 format before saving
      String? normalizedPhone;
      if (_phoneController.text.trim().isNotEmpty) {
        normalizedPhone = PhoneUtils.normalize(_phoneController.text.trim());
      }

      // Update profile
      await ref.read(authNotifierProvider).updateProfile(
            userId: user.id,
            name: _nameController.text.trim(),
            phone: normalizedPhone,
            bio: _bioController.text.trim().isEmpty
                ? null
                : _bioController.text.trim(),
            avatarUrl: avatarUrl,
            locationCounty: _selectedCounty,
            locationSubcounty: _selectedSubcounty,
          );

      if (mounted) {
        final message = newEmail != _originalEmail
            ? 'Profile updated! Please check your new email for verification.'
            : 'Profile updated successfully, ${_nameController.text}! ✨';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.green,
            duration: newEmail != _originalEmail 
                ? const Duration(seconds: 8)
                : const Duration(seconds: 3),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 10),
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _handleSave,
            ),
          ),
        );
      }
    } finally {
      setState(() {
        _isUploading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);
    final user = userAsync.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            children: [
              // Avatar picker
              GestureDetector(
                onTap: _pickImage,
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 60,
                      backgroundColor:
                          Theme.of(context).colorScheme.primaryContainer,
                      backgroundImage: _selectedImage != null
                          ? NetworkImage(_selectedImage!.path)
                          : (user?.avatarUrl != null
                              ? NetworkImage(user!.avatarUrl!)
                              : null),
                      child: _selectedImage == null && user?.avatarUrl == null
                          ? Icon(
                              Icons.person,
                              size: 60,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer,
                            )
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        child: const Icon(
                          Icons.camera_alt,
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tap to change photo',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 32),

              // Name
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Full Name*',
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter your name';
                  }
                  if (value.trim().length < 2) {
                    return 'Name must be at least 2 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Email
              TextFormField(
                controller: _emailController,
                decoration: InputDecoration(
                  labelText: 'Email*',
                  prefixIcon: const Icon(Icons.email),
                  helperText: _emailController.text != _originalEmail
                      ? 'Changing email requires verification'
                      : null,
                  helperMaxLines: 2,
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter your email';
                  }
                  final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                  if (!emailRegex.hasMatch(value.trim())) {
                    return 'Please enter a valid email';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Phone
              TextFormField(
                controller: _phoneController,
                decoration: InputDecoration(
                  labelText: 'Phone',
                  label: RichText(
                    text: TextSpan(
                      text: 'Phone ',
                      style: Theme.of(context).textTheme.bodyLarge,
                      children: [
                        TextSpan(
                          text: '(Optional)',
                          style: TextStyle(color: Colors.grey[600], fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  prefixIcon: const Icon(Icons.phone),
                  hintText: '0712345678 or +254712345678',
                ),
                keyboardType: TextInputType.phone,
                validator: PhoneUtils.validate,
              ),
              const SizedBox(height: 16),

              // County
              DropdownButtonFormField<String>(
                value: _selectedCounty,
                decoration: const InputDecoration(
                  labelText: 'County*',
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

              // Sub-county
              TextFormField(
                initialValue: _selectedSubcounty,
                decoration: InputDecoration(
                  labelText: 'Sub-County',
                  label: RichText(
                    text: TextSpan(
                      text: 'Sub-County ',
                      style: Theme.of(context).textTheme.bodyLarge,
                      children: [
                        TextSpan(
                          text: '(Optional)',
                          style: TextStyle(color: Colors.grey[600], fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  prefixIcon: const Icon(Icons.location_city),
                ),
                onChanged: (value) {
                  _selectedSubcounty = value.isEmpty ? null : value;
                },
              ),
              const SizedBox(height: 16),

              // Bio
              TextFormField(
                controller: _bioController,
                decoration: InputDecoration(
                  labelText: 'Bio',
                  label: RichText(
                    text: TextSpan(
                      text: 'Bio ',
                      style: Theme.of(context).textTheme.bodyLarge,
                      children: [
                        TextSpan(
                          text: '(Optional)',
                          style: TextStyle(color: Colors.grey[600], fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  hintText: 'Tell us about yourself...',
                  alignLabelWithHint: true,
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(bottom: 80),
                    child: Icon(Icons.info),
                  ),
                ),
                maxLines: 5,
                maxLength: 300,
                textInputAction: TextInputAction.newline,
              ),
              const SizedBox(height: 32),

              // Save button
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isUploading ? null : _handleSave,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: _isUploading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Save Changes'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

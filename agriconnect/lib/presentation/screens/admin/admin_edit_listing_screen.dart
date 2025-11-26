import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../application/providers/app_providers.dart';
import '../../../application/notifiers/crop_notifier.dart';
import '../../../core/constants/kenya_counties.dart';
import '../../../core/utils/error_handler.dart';
import '../../../domain/entities/crop.dart';
import 'admin_layout.dart';

/// Admin-specific listing edit screen
/// Wrapped in AdminLayout with additional admin controls
class AdminEditListingScreen extends ConsumerStatefulWidget {
  final Crop crop;

  const AdminEditListingScreen({super.key, required this.crop});

  @override
  ConsumerState<AdminEditListingScreen> createState() => _AdminEditListingScreenState();
}

class _AdminEditListingScreenState extends ConsumerState<AdminEditListingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cropNameController = TextEditingController();
  final _priceController = TextEditingController();
  final _quantityController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _subcountyController = TextEditingController();

  CropCategory? _selectedCategory;
  UnitType? _selectedUnit;
  String? _selectedCounty;
  String? _selectedSubcounty;
  ListingStatus? _selectedStatus;
  
  // Existing images from database
  List<String> _existingImages = [];
  // New images to upload
  List<XFile> _newImages = [];
  
  // Admin-specific fields
  bool _isFeatured = false;
  String? _adminNotes;
  final _adminNotesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cropNameController.text = widget.crop.cropName;
    _priceController.text = widget.crop.price.toString();
    _quantityController.text = widget.crop.quantityAvailable.toString();
    _descriptionController.text = widget.crop.description ?? '';
    _subcountyController.text = widget.crop.locationSubcounty ?? '';
    _selectedCategory = widget.crop.category;
    _selectedUnit = widget.crop.unit;
    _selectedCounty = widget.crop.locationCounty;
    _selectedSubcounty = widget.crop.locationSubcounty;
    _selectedStatus = widget.crop.status;
    _existingImages = List.from(widget.crop.imageUrls ?? []);
    _isFeatured = widget.crop.isFeatured;
    _adminNotesController.text = widget.crop.adminNotes ?? '';
  }

  @override
  void dispose() {
    _cropNameController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    _descriptionController.dispose();
    _subcountyController.dispose();
    _adminNotesController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final totalImages = _existingImages.length + _newImages.length;
    if (totalImages >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maximum 5 images allowed')),
      );
      return;
    }

    final ImagePicker picker = ImagePicker();
    final List<XFile> images = await picker.pickMultiImage();
    
    if (images.isNotEmpty) {
      setState(() {
        _newImages.addAll(images);
        final remaining = 5 - _existingImages.length;
        if (_newImages.length > remaining) {
          _newImages = _newImages.sublist(0, remaining);
        }
      });
    }
  }

  void _removeExistingImage(int index) {
    setState(() {
      _existingImages.removeAt(index);
    });
  }

  void _removeNewImage(int index) {
    setState(() {
      _newImages.removeAt(index);
    });
  }

  Future<void> _handleUpdate() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ Please fix validation errors before saving'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber, color: Colors.orange),
            SizedBox(width: 8),
            Text('Confirm Update'),
          ],
        ),
        content: Text(
          'Update listing "${_cropNameController.text}"?\n\n'
          'Changes will be visible immediately to all users.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm Update'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => const AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Updating listing...'),
          ],
        ),
      ),
    );

    try {
      await ref.read(cropNotifierProvider).adminUpdateCrop(
        cropId: widget.crop.id,
        cropName: _cropNameController.text.trim(),
        category: _selectedCategory!,
        price: double.parse(_priceController.text),
        unit: _selectedUnit!,
        quantityAvailable: int.parse(_quantityController.text),
        description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
        locationCounty: _selectedCounty!,
        locationSubcounty: _selectedSubcounty?.isEmpty == true ? null : _selectedSubcounty,
        status: _selectedStatus!,
        existingImageUrls: _existingImages,
        newImages: _newImages,
        isFeatured: _isFeatured,
        adminNotes: _adminNotesController.text.trim().isEmpty ? null : _adminNotesController.text.trim(),
      );

      // Invalidate providers to refresh all screens
      ref.invalidate(cropProvider(widget.crop.id));
      ref.invalidate(adminListingsProvider);

      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '✅ "${_cropNameController.text}" updated successfully!',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
        
        Navigator.of(context).pop(true); // Return to listings
      }
    } catch (e) {
      print('❌ Admin edit error: $e'); // Log to console for debugging
      
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        
        final errorMessage = ErrorHandler.getUserMessage(e);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.error, color: Colors.white),
                    SizedBox(width: 8),
                    Text(
                      'Update Failed',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(errorMessage, style: const TextStyle(fontSize: 14)),
                const SizedBox(height: 4),
                Text(
                  'Error details: ${e.toString()}',
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 10),
            action: SnackBarAction(
              label: 'Dismiss',
              textColor: Colors.white,
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(loadingProvider);
    final theme = Theme.of(context);

    return AdminLayout(
      currentRoute: '/admin/listings',
      child: SingleChildScrollView(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 800),
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Edit Listing (Admin)',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'ID: ${widget.crop.id.substring(0, 8)}...',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Admin Controls Section
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.colorScheme.primary),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.admin_panel_settings, color: theme.colorScheme.onPrimaryContainer),
                            const SizedBox(width: 8),
                            Text(
                              'Admin Controls',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        
                        // Status Dropdown
                        DropdownButtonFormField<ListingStatus>(
                          value: _selectedStatus,
                          decoration: const InputDecoration(
                            labelText: 'Listing Status*',
                            border: OutlineInputBorder(),
                          ),
                          items: ListingStatus.values.map((status) {
                            return DropdownMenuItem(
                              value: status,
                              child: Text(status.value.toUpperCase()),
                            );
                          }).toList(),
                          onChanged: (value) => setState(() => _selectedStatus = value),
                          validator: (value) => value == null ? 'Required' : null,
                        ),
                        const SizedBox(height: 12),
                        
                        // Featured Toggle
                        SwitchListTile(
                          title: const Text('Featured Listing'),
                          subtitle: const Text('Show in featured section'),
                          value: _isFeatured,
                          onChanged: (value) => setState(() => _isFeatured = value),
                        ),
                        const SizedBox(height: 12),
                        
                        // Admin Notes
                        TextFormField(
                          controller: _adminNotesController,
                          decoration: const InputDecoration(
                            labelText: 'Admin Notes (Internal)',
                            hintText: 'Notes visible only to admins...',
                            border: OutlineInputBorder(),
                          ),
                          maxLines: 3,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Images Section
                  Text(
                    'Images',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  if (_existingImages.isNotEmpty || _newImages.isNotEmpty)
                    GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      children: [
                        ..._existingImages.asMap().entries.map((entry) {
                          return Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: CachedNetworkImage(
                                  imageUrl: entry.value,
                                  width: double.infinity,
                                  height: double.infinity,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => const Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                  errorWidget: (context, url, error) => Container(
                                    color: Colors.grey[300],
                                    child: const Icon(Icons.error),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: CircleAvatar(
                                  radius: 12,
                                  backgroundColor: Colors.red,
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    icon: const Icon(Icons.close, size: 16, color: Colors.white),
                                    onPressed: () => _removeExistingImage(entry.key),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }),
                        ..._newImages.asMap().entries.map((entry) {
                          return Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(
                                  File(entry.value.path),
                                  width: double.infinity,
                                  height: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      color: Colors.grey[300],
                                      child: const Icon(Icons.image),
                                    );
                                  },
                                ),
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: CircleAvatar(
                                  radius: 12,
                                  backgroundColor: Colors.red,
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    icon: const Icon(Icons.close, size: 16, color: Colors.white),
                                    onPressed: () => _removeNewImage(entry.key),
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 4,
                                left: 4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.green,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    'NEW',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }),
                      ],
                    ),
                  
                  const SizedBox(height: 12),
                  
                  if (_existingImages.length + _newImages.length < 5)
                    OutlinedButton.icon(
                      onPressed: _pickImages,
                      icon: const Icon(Icons.add_photo_alternate),
                      label: Text('Add Images (${_existingImages.length + _newImages.length}/5)'),
                    ),
                  
                  const SizedBox(height: 24),

                  // Listing Details
                  TextFormField(
                    controller: _cropNameController,
                    decoration: const InputDecoration(
                      labelText: 'Crop Name*',
                      hintText: 'e.g., Organic Tomatoes',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value?.isEmpty == true ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),

                  DropdownButtonFormField<CropCategory>(
                    value: _selectedCategory,
                    decoration: const InputDecoration(
                      labelText: 'Category*',
                      border: OutlineInputBorder(),
                    ),
                    items: CropCategory.values.map((cat) {
                      return DropdownMenuItem(
                        value: cat,
                        child: Text(cat.displayName),
                      );
                    }).toList(),
                    onChanged: (value) => setState(() => _selectedCategory = value),
                    validator: (value) => value == null ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _priceController,
                          decoration: const InputDecoration(
                            labelText: 'Price (KES)*',
                            prefixText: 'KSh ',
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                          validator: (value) {
                            if (value?.isEmpty == true) return 'Required';
                            if (double.tryParse(value!) == null) return 'Invalid';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<UnitType>(
                          value: _selectedUnit,
                          decoration: const InputDecoration(
                            labelText: 'Unit*',
                            border: OutlineInputBorder(),
                          ),
                          items: UnitType.values.map((unit) {
                            return DropdownMenuItem(
                              value: unit,
                              child: Text(unit.value),
                            );
                          }).toList(),
                          onChanged: (value) => setState(() => _selectedUnit = value),
                          validator: (value) => value == null ? 'Required' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _quantityController,
                    decoration: const InputDecoration(
                      labelText: 'Quantity Available*',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (value) {
                      if (value?.isEmpty == true) return 'Required';
                      if (int.tryParse(value!) == null) return 'Invalid';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  DropdownButtonFormField<String>(
                    value: _selectedCounty,
                    decoration: const InputDecoration(
                      labelText: 'County*',
                      border: OutlineInputBorder(),
                    ),
                    items: KenyaCounties.all.map((county) {
                      return DropdownMenuItem(value: county, child: Text(county));
                    }).toList(),
                    onChanged: (value) => setState(() {
                      _selectedCounty = value;
                      _selectedSubcounty = null;
                    }),
                    validator: (value) => value == null ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _subcountyController,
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
                      border: const OutlineInputBorder(),
                      hintText: 'Enter sub-county name',
                    ),
                    onChanged: (value) => _selectedSubcounty = value.isEmpty ? null : value,
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _descriptionController,
                    decoration: InputDecoration(
                      labelText: 'Description',
                      label: RichText(
                        text: TextSpan(
                          text: 'Description ',
                          style: Theme.of(context).textTheme.bodyLarge,
                          children: [
                            TextSpan(
                              text: '(Optional)',
                              style: TextStyle(color: Colors.grey[600], fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      hintText: 'Describe your crop...',
                      border: const OutlineInputBorder(),
                    ),
                    maxLines: 4,
                  ),
                  const SizedBox(height: 32),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: isLoading ? null : _handleUpdate,
                          child: isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text('Save Changes'),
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
    );
  }
}

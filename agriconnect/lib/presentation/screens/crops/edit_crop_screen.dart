import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../../../application/providers/app_providers.dart';
import '../../../application/notifiers/crop_notifier.dart';
import '../../../core/constants/kenya_counties.dart';
import '../../../core/utils/error_handler.dart';
import '../../../domain/entities/crop.dart';
import '../../../domain/entities/user.dart';
import '../admin/admin_layout.dart';

/// Unified edit screen for both farmers and admins
/// Farmers: Edit their own listing content (name, price, images, etc.)
/// Admins: Moderate listings (status, featured, admin notes) - content is READ-ONLY
class EditCropScreen extends ConsumerStatefulWidget {
  final Crop crop;
  final bool isAdminMode;

  const EditCropScreen({
    super.key, 
    required this.crop,
    this.isAdminMode = false,
  });

  @override
  ConsumerState<EditCropScreen> createState() => _EditCropScreenState();
}

class _EditCropScreenState extends ConsumerState<EditCropScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cropNameController = TextEditingController();
  final _priceController = TextEditingController();
  final _quantityController = TextEditingController();
  final _descriptionController = TextEditingController();

  CropCategory? _selectedCategory;
  UnitType? _selectedUnit;
  String? _selectedCounty;
  String? _selectedSubcounty;
  
  // Existing images from database
  List<String> _existingImages = [];
  // New images to upload
  List<XFile> _newImages = [];
  
  // Admin-only fields
  ListingStatus? _selectedStatus;
  bool _isFeatured = false;
  final _adminNotesController = TextEditingController();
  
  // Track original values for change detection
  late final String _originalCropName;
  late final double _originalPrice;
  late final int _originalQuantity;
  late final String _originalDescription;
  late final CropCategory _originalCategory;
  late final UnitType _originalUnit;
  late final String? _originalCounty;
  late final String? _originalSubcounty;
  late final int _originalImageCount;

  @override
  void initState() {
    super.initState();
    // Pre-fill form with existing crop data
    _cropNameController.text = widget.crop.cropName;
    _priceController.text = widget.crop.price.toString();
    _quantityController.text = widget.crop.quantityAvailable.toString();
    _descriptionController.text = widget.crop.description ?? '';
    _selectedCategory = widget.crop.category;
    _selectedUnit = widget.crop.unit;
    _selectedCounty = widget.crop.locationCounty;
    _selectedSubcounty = widget.crop.locationSubcounty;
    _existingImages = List.from(widget.crop.imageUrls ?? []);
    
    // Admin fields
    _selectedStatus = widget.crop.status;
    _isFeatured = widget.crop.isFeatured;
    _adminNotesController.text = widget.crop.adminNotes ?? '';
    
    // Store original values
    _originalCropName = widget.crop.cropName;
    _originalPrice = widget.crop.price;
    _originalQuantity = widget.crop.quantityAvailable;
    _originalDescription = widget.crop.description ?? '';
    _originalCategory = widget.crop.category;
    _originalUnit = widget.crop.unit;
    _originalCounty = widget.crop.locationCounty;
    _originalSubcounty = widget.crop.locationSubcounty;
    _originalImageCount = widget.crop.imageUrls?.length ?? 0;
    
    // Add listeners to detect changes
    _cropNameController.addListener(() => setState(() {}));
    _priceController.addListener(() => setState(() {}));
    _quantityController.addListener(() => setState(() {}));
    _descriptionController.addListener(() => setState(() {}));
  }
  
  bool get _hasChanges {
    return _cropNameController.text != _originalCropName ||
        _priceController.text != _originalPrice.toString() ||
        _quantityController.text != _originalQuantity.toString() ||
        _descriptionController.text != _originalDescription ||
        _selectedCategory != _originalCategory ||
        _selectedUnit != _originalUnit ||
        _selectedCounty != _originalCounty ||
        _selectedSubcounty != _originalSubcounty ||
        _newImages.isNotEmpty ||
        _existingImages.length != _originalImageCount;
  }

  InputDecoration _buildDecoration(String label, bool hasChanged) {
    return InputDecoration(
      labelText: label,
      suffixIcon: hasChanged
          ? const Tooltip(
              message: 'Changed',
              child: Icon(Icons.edit, color: Colors.orange, size: 20),
            )
          : null,
      border: hasChanged
          ? OutlineInputBorder(
              borderSide: BorderSide(color: Colors.orange.shade300, width: 2),
            )
          : null,
      enabledBorder: hasChanged
          ? OutlineInputBorder(
              borderSide: BorderSide(color: Colors.orange.shade300, width: 2),
            )
          : null,
    );
  }

  @override
  void dispose() {
    _cropNameController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    _descriptionController.dispose();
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
      // Validate file size and type
      final validImages = <XFile>[];
      final List<String> errors = [];
      const maxSizeBytes = 5 * 1024 * 1024; // 5MB
      const allowedTypes = ['jpg', 'jpeg', 'png', 'webp'];
      
      for (final image in images) {
        // Check file size
        final bytes = await image.readAsBytes();
        if (bytes.length > maxSizeBytes) {
          errors.add('${image.name}: Exceeds 5MB');
          continue;
        }
        
        // Check file type
        final extension = image.name.split('.').last.toLowerCase();
        if (!allowedTypes.contains(extension)) {
          errors.add('${image.name}: Invalid type');
          continue;
        }
        
        validImages.add(image);
      }
      
      // Show errors if any
      if (errors.isNotEmpty && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Skipped ${errors.length} invalid image(s)'),
            backgroundColor: Colors.red,
          ),
        );
      }
      
      if (validImages.isNotEmpty) {
        setState(() {
          _newImages.addAll(validImages);
          // Limit total to 5 images
          final remaining = 5 - _existingImages.length;
          if (_newImages.length > remaining) {
            _newImages = _newImages.sublist(0, remaining);
          }
        });
      }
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
    if (!_formKey.currentState!.validate()) return;

    final userAsync = ref.read(currentUserProvider);
    final user = userAsync.value;
    if (user == null) return;

    final isAdmin = user.role == UserRole.admin;
    final isFarmerOwner = user.id == widget.crop.farmerId;

    // Dismiss any existing errors
    if (context.mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
    }

    // Show loading dialog
    if (context.mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Saving changes...'),
                ],
              ),
            ),
          ),
        ),
      );
    }

    try {
      if (widget.isAdminMode && isAdmin) {
        // Admin moderation: Only update status, featured, and admin notes
        debugPrint('🔧 Admin updating crop: ${widget.crop.id}');
        debugPrint('Status: ${_selectedStatus?.value}');
        debugPrint('Featured: $_isFeatured');
        debugPrint('Admin notes: ${_adminNotesController.text}');
        
        // Confirm status change if status is being modified
        if (_selectedStatus != widget.crop.status) {
          // Close loading dialog temporarily
          if (context.mounted) Navigator.pop(context);
          
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Confirm Status Change'),
              content: Text(
                'Change listing status from \"${widget.crop.status.value}\" to \"${_selectedStatus?.value}\"?\\n\\nThe farmer will be notified of this change.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Confirm'),
                ),
              ],
            ),
          );
          
          if (confirmed != true && context.mounted) {
            // User cancelled, dismiss everything
            ScaffoldMessenger.of(context).clearSnackBars();
            return;
          }
          
          // Re-show loading dialog
          if (context.mounted) {
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (context) => const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Saving changes...'),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }
        }
        
        await ref.read(cropNotifierProvider).adminUpdateCrop(
          cropId: widget.crop.id,
          cropName: widget.crop.cropName, // Keep original
          category: widget.crop.category, // Keep original
          price: widget.crop.price, // Keep original
          unit: widget.crop.unit, // Keep original
          quantityAvailable: widget.crop.quantityAvailable, // Keep original
          description: widget.crop.description, // Keep original
          locationCounty: widget.crop.locationCounty, // Keep original
          locationSubcounty: widget.crop.locationSubcounty, // Keep original
          status: _selectedStatus!,
          existingImageUrls: _existingImages, // Keep original
          newImages: [], // Admins don't add images
          isFeatured: _isFeatured,
          adminNotes: _adminNotesController.text.trim().isEmpty 
              ? null 
              : _adminNotesController.text.trim(),
        );
        
        debugPrint('✅ Admin update successful');

        // Close loading dialog
        if (context.mounted) Navigator.pop(context);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.admin_panel_settings, color: Colors.white),
                  SizedBox(width: 12),
                  Text('Listing moderated successfully! ✅'),
                ],
              ),
              backgroundColor: Colors.blue,
            ),
          );
          context.pop(true);
        }
      } else if (isFarmerOwner) {
        // Farmer update: Full content editing
        final totalImages = _existingImages.length + _newImages.length;
        if (totalImages == 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please keep at least one image')),
          );
          return;
        }

        await ref.read(cropNotifierProvider).updateCrop(
          cropId: widget.crop.id,
          cropName: _cropNameController.text.trim(),
          category: _selectedCategory!,
          price: double.parse(_priceController.text),
          unit: _selectedUnit!,
          quantityAvailable: int.parse(_quantityController.text),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          locationCounty: _selectedCounty!,
          locationSubcounty: _selectedSubcounty?.trim().isEmpty == true
              ? null
              : _selectedSubcounty,
          existingImageUrls: _existingImages,
          newImages: _newImages,
        );

        // Close loading dialog
        if (context.mounted) Navigator.pop(context);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 12),
                  Text('\"${_cropNameController.text}\" updated successfully! ✅'),
                ],
              ),
              backgroundColor: Colors.green,
            ),
          );
          context.pop();
        }
      } else {
        // Not authorized - close loading dialog first
        if (context.mounted) Navigator.pop(context);
        
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.error, color: Colors.white),
                  SizedBox(width: 12),
                  Text('You are not authorized to edit this listing'),
                ],
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Error updating crop: $e');
      debugPrint('Stack trace: $stackTrace');
      
      // Close loading dialog
      if (context.mounted) Navigator.pop(context);
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text(ErrorHandler.getUserMessage(e))),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 8),
            action: SnackBarAction(
              label: 'DISMISS',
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
    final userAsync = ref.watch(currentUserProvider);
    final user = userAsync.value;
    final isAdmin = user?.role == UserRole.admin;
    final isFarmerOwner = user?.id == widget.crop.farmerId;

    final content = Scaffold(
      appBar: AppBar(
        title: const Text('Edit Listing'),
      ),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Changes Summary Banner
            if (_hasChanges)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  border: Border.all(color: Colors.orange.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.edit_note, color: Colors.orange.shade700),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Unsaved Changes',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.orange.shade900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Modified fields are highlighted with an orange border',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.orange.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            
            // Images section
            const Text(
              'Images',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            
            // Existing images grid
            if (_existingImages.isNotEmpty || _newImages.isNotEmpty)
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                children: [
                  // Existing images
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
                  // New images
                  ..._newImages.asMap().entries.map((entry) {
                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            entry.value.path,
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
                        // "NEW" badge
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
            
            // Add images button
            if (_existingImages.length + _newImages.length < 5)
              OutlinedButton.icon(
                onPressed: _pickImages,
                icon: const Icon(Icons.add_photo_alternate),
                label: Text('Add Images (${_existingImages.length + _newImages.length}/5)'),
              ),
            
            const SizedBox(height: 24),

            // Crop name
            TextFormField(
              controller: _cropNameController,
              enabled: !widget.isAdminMode || isFarmerOwner,
              decoration: _buildDecoration(
                'Crop Name*',
                _cropNameController.text != _originalCropName,
              ).copyWith(
                hintText: 'e.g., Organic Tomatoes',
                suffixIcon: widget.isAdminMode && isAdmin ? const Icon(Icons.lock, size: 16) : null,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter crop name';
                }
                if (value.trim().length < 3) {
                  return 'Crop name must be at least 3 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Category
            DropdownButtonFormField<CropCategory>(
              value: _selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Category*',
              ),
              items: CropCategory.values.map((category) {
                return DropdownMenuItem(
                  value: category,
                  child: Text(category.displayName),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedCategory = value;
                });
              },
              validator: (value) {
                if (value == null) {
                  return 'Please select a category';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Price and Unit row
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _priceController,
                    decoration: _buildDecoration(
                      'Price (KES)*',
                      _priceController.text != _originalPrice.toString(),
                    ).copyWith(prefixText: 'KES '),
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                    ],
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required';
                      }
                      final price = double.tryParse(value);
                      if (price == null || price <= 0) {
                        return 'Invalid price';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<UnitType>(
                    value: _selectedUnit,
                    decoration: const InputDecoration(
                      labelText: 'Unit*',
                    ),
                    items: UnitType.values.map((unit) {
                      return DropdownMenuItem(
                        value: unit,
                        child: Text(unit.displayName),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedUnit = value;
                      });
                    },
                    validator: (value) {
                      if (value == null) {
                        return 'Required';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Quantity
            TextFormField(
              controller: _quantityController,
              decoration: _buildDecoration(
                'Quantity Available*',
                _quantityController.text != _originalQuantity.toString(),
              ).copyWith(hintText: 'e.g., 100'),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter quantity';
                }
                final qty = int.tryParse(value);
                if (qty == null || qty < 0) {
                  return 'Invalid quantity';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // County
            DropdownButtonFormField<String>(
              value: _selectedCounty,
              decoration: const InputDecoration(
                labelText: 'County*',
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
                  return 'Please select county';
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
                hintText: 'e.g., Kikuyu',
              ),
              onChanged: (value) {
                _selectedSubcounty = value;
              },
            ),
            const SizedBox(height: 16),

            // Description
            TextFormField(
              controller: _descriptionController,
              decoration: _buildDecoration(
                'Description (Optional)',
                _descriptionController.text != _originalDescription,
              ).copyWith(
                hintText: 'Tell buyers about your crop...',
                alignLabelWithHint: true,
              ),
              maxLines: 4,
              maxLength: 500,
            ),
            const SizedBox(height: 32),

            // ADMIN MODERATION SECTION (only visible to admins in admin mode)
            if (widget.isAdminMode && isAdmin) ...[
              Divider(height: 48, thickness: 2, color: Colors.blue.shade100),
              
              // Admin Section Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200, width: 2),
                ),
                child: Row(
                  children: [
                    Icon(Icons.admin_panel_settings, color: Colors.blue.shade700, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Admin Moderation',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Farmer content above is READ-ONLY. Only moderate status and visibility below.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Listing Status
              DropdownButtonFormField<ListingStatus>(
                value: _selectedStatus,
                decoration: InputDecoration(
                  labelText: 'Listing Status*',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.toggle_on),
                  helperText: 'Approve, reject, or suspend this listing',
                ),
                items: ListingStatus.values.map((status) {
                  IconData icon;
                  Color color;
                  switch (status) {
                    case ListingStatus.available:
                      icon = Icons.check_circle;
                      color = Colors.green;
                      break;
                    case ListingStatus.sold:
                      icon = Icons.shopping_cart;
                      color = Colors.blue;
                      break;
                    case ListingStatus.expired:
                      icon = Icons.access_time;
                      color = Colors.grey;
                      break;
                  }
                  return DropdownMenuItem(
                    value: status,
                    child: Row(
                      children: [
                        Icon(icon, size: 18, color: color),
                        const SizedBox(width: 8),
                        Text(status.value.toUpperCase()),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) => setState(() => _selectedStatus = value),
                validator: (value) => value == null ? 'Required' : null,
              ),
              const SizedBox(height: 16),

              // Featured Toggle
              SwitchListTile(
                title: const Text('Feature This Listing'),
                subtitle: const Text('Featured listings appear at the top of search results'),
                value: _isFeatured,
                onChanged: (value) => setState(() => _isFeatured = value),
                secondary: Icon(
                  _isFeatured ? Icons.star : Icons.star_border,
                  color: _isFeatured ? Colors.amber : Colors.grey,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
              ),
              const SizedBox(height: 16),

              // Admin Notes
              TextFormField(
                controller: _adminNotesController,
                decoration: InputDecoration(
                  labelText: 'Admin Notes (Internal)',
                  hintText: 'Add internal notes (not visible to farmer)',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.note),
                  helperText: 'Only visible to admins',
                  helperMaxLines: 2,
                ),
                maxLines: 4,
                maxLength: 500,
              ),
              const SizedBox(height: 24),
            ],

            // Update button
            FilledButton(
              onPressed: (widget.isAdminMode || _hasChanges) && !isLoading ? _handleUpdate : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Update Listing'),
              ),
            ),
            const SizedBox(height: 16),

            // Mark as Sold button
            if (widget.crop.status == ListingStatus.available)
              OutlinedButton(
                onPressed: isLoading ? null : _handleMarkAsSold,
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('Mark as Sold'),
                ),
              ),
            const SizedBox(height: 16),

            // Delete button
            OutlinedButton(
              onPressed: isLoading ? null : _handleDelete,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
              ),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('Delete Listing'),
              ),
            ),
          ],
        ),
      ),
    );

    // Wrap in AdminLayout if in admin mode
    if (widget.isAdminMode && isAdmin) {
      return AdminLayout(
        currentRoute: '/admin/listings',
        child: content,
      );
    }

    return content;
  }

  Future<void> _handleMarkAsSold() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark as Sold'),
        content: const Text('Are you sure this crop has been sold?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Mark as Sold'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final cropNotifier = ref.read(cropNotifierProvider);
      await cropNotifier.markAsSold(widget.crop.id);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Crop marked as sold'),
            backgroundColor: Colors.green,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to mark as sold: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Listing'),
        content: const Text('Are you sure? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final cropNotifier = ref.read(cropNotifierProvider);
      await cropNotifier.deleteCrop(
        widget.crop.id,
        widget.crop.imageUrls,
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Listing deleted'),
            backgroundColor: Colors.green,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete listing: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

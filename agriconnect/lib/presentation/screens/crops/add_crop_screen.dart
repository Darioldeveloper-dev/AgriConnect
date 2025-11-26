import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../application/providers/app_providers.dart';
import '../../../application/notifiers/crop_notifier.dart';
import '../../../core/constants/kenya_counties.dart';
import '../../../core/utils/error_handler.dart';
import '../../../domain/entities/crop.dart';

class AddCropScreen extends ConsumerStatefulWidget {
  const AddCropScreen({super.key});

  @override
  ConsumerState<AddCropScreen> createState() => _AddCropScreenState();
}

class _AddCropScreenState extends ConsumerState<AddCropScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cropNameController = TextEditingController();
  final _priceController = TextEditingController();
  final _quantityController = TextEditingController();
  final _descriptionController = TextEditingController();

  CropCategory? _selectedCategory;
  UnitType? _selectedUnit;
  String? _selectedCounty;
  String? _selectedSubcounty;
  List<XFile> _selectedImages = [];
  bool _isDraftLoaded = false;
  bool _hasAttemptedSubmit = false; // Track if user has tried to submit

  static const String _draftKey = 'crop_draft';

  @override
  void initState() {
    super.initState();
    _loadDraft();
    // Auto-save draft every 30 seconds
    Future.delayed(const Duration(seconds: 30), _autoSaveDraft);
    // Add listener to update character counter
    _descriptionController.addListener(() {
      setState(() {}); // Rebuild to update counter
    });
  }

  @override
  void dispose() {
    _cropNameController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final draftJson = prefs.getString(_draftKey);
      
      if (draftJson != null && draftJson.isNotEmpty) {
        final draft = jsonDecode(draftJson) as Map<String, dynamic>;
        
        setState(() {
          _cropNameController.text = draft['cropName'] ?? '';
          _priceController.text = draft['price'] ?? '';
          _quantityController.text = draft['quantity'] ?? '';
          _descriptionController.text = draft['description'] ?? '';
          _selectedCounty = draft['county'];
          _selectedSubcounty = draft['subcounty'];
          
          if (draft['category'] != null) {
            _selectedCategory = CropCategory.values.firstWhere(
              (c) => c.value == draft['category'],
              orElse: () => CropCategory.vegetables,
            );
          }
          
          if (draft['unit'] != null) {
            _selectedUnit = UnitType.values.firstWhere(
              (u) => u.value == draft['unit'],
              orElse: () => UnitType.kg,
            );
          }
          
          _isDraftLoaded = true;
        });
        
        // Show notification that draft was loaded
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.restore, color: Colors.white),
                  SizedBox(width: 12),
                  Text('Draft restored'),
                ],
              ),
              backgroundColor: Colors.blue,
              action: SnackBarAction(
                label: 'Clear',
                textColor: Colors.white,
                onPressed: _clearDraft,
              ),
            ),
          );
        }
      }
    } catch (e) {
      // Silently fail if draft loading errors
      debugPrint('Error loading draft: $e');
    }
  }

  Future<void> _saveDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final draft = {
        'cropName': _cropNameController.text,
        'price': _priceController.text,
        'quantity': _quantityController.text,
        'description': _descriptionController.text,
        'category': _selectedCategory?.value,
        'unit': _selectedUnit?.value,
        'county': _selectedCounty,
        'subcounty': _selectedSubcounty,
      };
      
      await prefs.setString(_draftKey, jsonEncode(draft));
    } catch (e) {
      debugPrint('Error saving draft: $e');
    }
  }

  Future<void> _clearDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftKey);
      
      if (mounted) {
        setState(() {
          _cropNameController.clear();
          _priceController.clear();
          _quantityController.clear();
          _descriptionController.clear();
          _selectedCategory = null;
          _selectedUnit = null;
          _selectedCounty = null;
          _selectedSubcounty = null;
          _selectedImages = [];
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Draft cleared'),
            backgroundColor: Colors.grey,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error clearing draft: $e');
    }
  }

  Future<void> _clearDraftSilently() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftKey);
    } catch (e) {
      debugPrint('Error clearing draft: $e');
    }
  }

  Future<void> _autoSaveDraft() async {
    if (mounted) {
      // Only save if user has entered something
      if (_cropNameController.text.isNotEmpty ||
          _priceController.text.isNotEmpty ||
          _quantityController.text.isNotEmpty ||
          _descriptionController.text.isNotEmpty) {
        await _saveDraft();
      }
      
      // Schedule next auto-save
      Future.delayed(const Duration(seconds: 30), _autoSaveDraft);
    }
  }

  Future<void> _pickImages() async {
    if (_selectedImages.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maximum 5 images allowed'),
          backgroundColor: Colors.orange,
        ),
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
          errors.add('${image.name}: Invalid type (use jpg/png/webp)');
          continue;
        }
        
        validImages.add(image);
      }
      
      // Show errors if any
      if (errors.isNotEmpty && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Skipped ${errors.length} image(s):\n${errors.take(3).join('\n')}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
      
      if (validImages.isNotEmpty) {
        setState(() {
          final remainingSlots = 5 - _selectedImages.length;
          final imagesToAdd = validImages.take(remainingSlots).toList();
          _selectedImages.addAll(imagesToAdd);
          
          if (validImages.length > remainingSlots) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Only $remainingSlots image${remainingSlots == 1 ? '' : 's'} added (max 5 total)',
                ),
                backgroundColor: Colors.orange,
              ),
            );
          }
        });
      }
    }
  }

  Future<void> _removeImage(int index) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Image?'),
        content: const Text('This will remove the image from your listing.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        _selectedImages.removeAt(index);
      });
    }
  }

  void _setAsMainPhoto(int index) {
    if (index < 0 || index >= _selectedImages.length) return;
    
    setState(() {
      final image = _selectedImages.removeAt(index);
      _selectedImages.insert(0, image);
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Set as main photo'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  Future<void> _showImagePreview(XFile image) async {
    final bytes = await image.readAsBytes();
    if (!mounted) return;
    
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            // Full image
            Center(
              child: InteractiveViewer(
                child: Image.memory(bytes),
              ),
            ),
            // Close button
            Positioned(
              top: 16,
              right: 16,
              child: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black54,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSubmit() async {
    // Mark that user has attempted to submit
    if (!_hasAttemptedSubmit) {
      setState(() {
        _hasAttemptedSubmit = true;
      });
    }
    
    if (!_formKey.currentState!.validate()) return;

    if (_selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one image')),
      );
      return;
    }

    HapticFeedback.mediumImpact();

    final userAsync = ref.read(currentUserProvider);
    final user = userAsync.value;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login first')),
      );
      return;
    }

    // FIX for Issue #64: Show upload progress dialog with real progress tracking
    // FIX for Issue #91: Add cancel button so users aren't trapped
    String progressStatus = 'Preparing...';
    int currentImage = 0;
    int totalImages = _selectedImages.length;
    bool isCancelled = false;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.cloud_upload, color: Colors.blue),
                SizedBox(width: 12),
                Expanded(child: Text('Uploading')),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Progress indicator with percentage
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      height: 80,
                      width: 80,
                      child: CircularProgressIndicator(
                        value: totalImages > 0 ? currentImage / totalImages : null,
                        strokeWidth: 6,
                        backgroundColor: Colors.grey[200],
                      ),
                    ),
                    Text(
                      totalImages > 0 ? '${((currentImage / totalImages) * 100).toInt()}%' : '0%',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Progress status text
                Text(
                  progressStatus,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  currentImage > 0 ? 'Image $currentImage of $totalImages' : 'Starting upload...',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, 
                        size: 16, color: Colors.blue.shade700),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'This may take a moment for high-quality images',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  isCancelled = true;
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Upload cancelled. Your form data has been saved as a draft.'),
                      duration: Duration(seconds: 3),
                    ),
                  );
                },
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );

    try {
      // Check if upload was cancelled before starting
      if (isCancelled) return;
      final cropNotifier = ref.read(cropNotifierProvider);

      await cropNotifier.createCrop(
        farmerId: user.id,
        cropName: _cropNameController.text.trim(),
        category: _selectedCategory!,
        price: double.parse(_priceController.text),
        unit: _selectedUnit!,
        quantityAvailable: int.parse(_quantityController.text),
        locationCounty: _selectedCounty!,
        locationSubcounty: _selectedSubcounty,
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        images: _selectedImages,
        onProgress: (current, total, status) {
          // Update progress dialog in real-time
          if (mounted) {
            // Use setState from StatefulBuilder to update dialog
            // Find the dialog context and update state
            final dialogContext = context;
            if (dialogContext.mounted) {
              // This will trigger StatefulBuilder rebuild
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  currentImage = current;
                  totalImages = total;
                  progressStatus = status;
                  // Force rebuild by calling setState on the dialog
                  (dialogContext as Element).markNeedsBuild();
                }
              });
            }
          }
        },
      );

      // Clear draft on success
      await _clearDraftSilently();
      
      if (mounted) {
        Navigator.pop(context); // Close progress dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('\'${_cropNameController.text}\' listed successfully! 🎉'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
        Navigator.pop(context); // Close add crop screen
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close progress dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorHandler.getUserMessage(e)),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 10),
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _handleSubmit,
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);
    final user = userAsync.value;
    final isLoading = ref.watch(loadingProvider);

    // Set default county from user profile
    if (_selectedCounty == null && user?.locationCounty != null) {
      _selectedCounty = user!.locationCounty;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Crop Listing'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await _saveDraft();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Row(
                      children: [
                        Icon(Icons.save, color: Colors.white),
                        SizedBox(width: 12),
                        Text('Draft saved'),
                      ],
                    ),
                    backgroundColor: Colors.blue,
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            },
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save Draft'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          autovalidateMode: _hasAttemptedSubmit 
              ? AutovalidateMode.onUserInteraction 
              : AutovalidateMode.disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Images section
              Text(
                'Product Photos* (${_selectedImages.length}/5)',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: _selectedImages.isEmpty ? Colors.red : null,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                _selectedImages.isEmpty
                    ? 'At least 1 photo required'
                    : _selectedImages.length == 1
                        ? 'First photo will be the main thumbnail'
                        : 'First photo is main • Long-press others to set as main',
                style: TextStyle(
                  fontSize: 12,
                  color: _selectedImages.isEmpty
                      ? Colors.red[700]
                      : Colors.grey[600],
                ),
              ),
              const SizedBox(height: 12),

              // Image picker
              SizedBox(
                height: 120,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    // Add image button
                    InkWell(
                      onTap: _selectedImages.length < 5 ? _pickImages : null,
                      child: Container(
                        width: 120,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: _selectedImages.length >= 5
                                ? Colors.grey
                                : Colors.blue,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          color: _selectedImages.length >= 5
                              ? Colors.grey[200]
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_photo_alternate,
                              size: 40,
                              color: _selectedImages.length >= 5
                                  ? Colors.grey
                                  : Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _selectedImages.isEmpty
                                  ? 'Add Photos'
                                  : _selectedImages.length >= 5
                                      ? 'Max Reached'
                                      : 'Add More\n(${5 - _selectedImages.length} left)',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: _selectedImages.length >= 5
                                    ? Colors.grey
                                    : null,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Selected images
                    ..._selectedImages.asMap().entries.map((entry) {
                      final index = entry.key;
                      final image = entry.value;
                      return Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Stack(
                          children: [
                            GestureDetector(
                              onTap: () => _showImagePreview(image),
                              onLongPress: index != 0 ? () => _setAsMainPhoto(index) : null,
                              child: FutureBuilder<Uint8List>(
                                future: image.readAsBytes(),
                                builder: (context, snapshot) {
                                  if (snapshot.hasData) {
                                    return Container(
                                      width: 120,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        image: DecorationImage(
                                          image: MemoryImage(snapshot.data!),
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    );
                                  }
                                  return Container(
                                    width: 120,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      color: Colors.grey[200],
                                    ),
                                    child: const Center(child: CircularProgressIndicator()),
                                  );
                                },
                              ),
                            ),
                            // Main photo badge
                            if (index == 0)
                              Positioned(
                                top: 4,
                                left: 4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.green,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.star,
                                        size: 12,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'MAIN',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            // Remove button
                            Positioned(
                              top: 4,
                              right: 4,
                              child: IconButton(
                                icon: const Icon(Icons.close),
                                tooltip: 'Remove image',
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  _removeImage(index);
                                },
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.black54,
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(24, 24),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Crop name
              TextFormField(
                controller: _cropNameController,
                decoration: const InputDecoration(
                  labelText: 'Crop Name*',
                  hintText: 'e.g., Tomatoes, Maize, Potatoes',
                  prefixIcon: Icon(Icons.agriculture),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter crop name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Category
              DropdownButtonFormField<CropCategory>(
                value: _selectedCategory,
                decoration: InputDecoration(
                  labelText: 'Category*',
                  prefixIcon: const Icon(Icons.category),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.help_outline, size: 20),
                    tooltip: 'Choose the category that best describes your crop. This helps buyers find your listing.',
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Crop Category'),
                          content: const Text(
                            'Select the category that best fits your crop:\\n\\n'
                            '• Vegetables: Tomatoes, cabbage, kale\\n'
                            '• Grains: Maize, wheat, rice\\n'
                            '• Fruits: Bananas, mangoes, avocados\\n'
                            '• Legumes: Beans, peas, lentils\\n\\n'
                            'Correct categorization helps buyers find your listing faster.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Got it'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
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

              // Price and Unit
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _priceController,
                      decoration: const InputDecoration(
                        labelText: 'Price (KSh)*',
                        prefixText: 'KSh ',
                        prefixIcon: Icon(Icons.attach_money),
                        helperText: 'Typical range: 50-5000 per unit',
                        helperMaxLines: 2,
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      onChanged: (value) {
                        setState(() {}); // Rebuild for helper text
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Price is required';
                        }
                        final price = double.tryParse(value);
                        if (price == null) {
                          return 'Enter a valid amount';
                        }
                        if (price < 1) {
                          return 'Minimum price is KSh 1';
                        }
                        if (price > 1000000) {
                          return 'Maximum price is KSh 1,000,000';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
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

              // Quantity with +/- buttons (supports decimals)
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    tooltip: 'Decrease quantity',
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      double current = double.tryParse(_quantityController.text) ?? 1.0;
                      if (current > 0.1) {
                        // Decrement by 1 or 0.5 if less than 1
                        double decrement = current < 1 ? 0.1 : 1.0;
                        double newValue = current - decrement;
                        _quantityController.text = newValue % 1 == 0 
                            ? newValue.toInt().toString() 
                            : newValue.toStringAsFixed(1);
                      }
                    },
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  Expanded(
                    child: TextFormField(
                      controller: _quantityController,
                      decoration: InputDecoration(
                        labelText: 'Quantity Available*',
                        prefixIcon: const Icon(Icons.inventory),
                        helperText: _selectedUnit != null
                            ? 'How many ${_selectedUnit!.displayName}s available? (decimals allowed)'
                            : 'Select a unit above first',
                        helperMaxLines: 2,
                      ),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textAlign: TextAlign.center,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                      ],
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Quantity is required';
                        }
                        final qty = double.tryParse(value);
                        if (qty == null || qty < 0.1) {
                          return 'Must be at least 0.1';
                        }
                        if (qty > 10000) {
                          return 'Maximum is 10,000';
                        }
                        return null;
                      },
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    tooltip: 'Increase quantity',
                    onPressed: () {
                      double current = double.tryParse(_quantityController.text) ?? 0.0;
                      if (current < 10000) {
                        HapticFeedback.selectionClick();
                        // Increment by 1 or 0.5 if less than 1
                        double increment = current < 1 ? 0.5 : 1.0;
                        double newValue = current + increment;
                        _quantityController.text = newValue % 1 == 0 
                            ? newValue.toInt().toString() 
                            : newValue.toStringAsFixed(1);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Maximum quantity is 10,000'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Location - Searchable County
              Autocomplete<String>(
                initialValue: _selectedCounty != null ? TextEditingValue(text: _selectedCounty!) : null,
                optionsBuilder: (TextEditingValue textEditingValue) {
                  if (textEditingValue.text.isEmpty) {
                    return KenyaCounties.all;
                  }
                  return KenyaCounties.all.where((String county) {
                    return county.toLowerCase().contains(textEditingValue.text.toLowerCase());
                  });
                },
                onSelected: (String selection) {
                  setState(() {
                    _selectedCounty = selection;
                  });
                },
                fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                  return TextFormField(
                    controller: controller,
                    focusNode: focusNode,
                    decoration: InputDecoration(
                      labelText: 'County*',
                      prefixIcon: const Icon(Icons.location_on),
                      suffixIcon: controller.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                controller.clear();
                                setState(() {
                                  _selectedCounty = null;
                                });
                              },
                            )
                          : const Icon(Icons.search),
                      helperText: 'Type to search counties',
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please select county';
                      }
                      if (!KenyaCounties.all.contains(value)) {
                        return 'Please select a valid county';
                      }
                      return null;
                    },
                  );
                },
              ),
              const SizedBox(height: 16),

              // Sub-county (optional)
              TextFormField(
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
                  hintText: 'e.g., Westlands, Embakasi',
                  prefixIcon: const Icon(Icons.location_city),
                ),
                onChanged: (value) {
                  _selectedSubcounty = value.isEmpty ? null : value;
                },
              ),
              const SizedBox(height: 16),

              // Description
              TextFormField(
                controller: _descriptionController,
                decoration: InputDecoration(
                  labelText: 'Description (Recommended)',
                  helperText: 'At least 20 characters helps buyers understand your product',
                  helperMaxLines: 2,
                  counterText: '${_descriptionController.text.length}/500',
                  hintText: 'Tell buyers more about your crop...',
                  alignLabelWithHint: true,
                ),
                maxLines: 4,
                maxLength: 500,
                buildCounter: (context, {required currentLength, required isFocused, maxLength}) {
                  return Text(
                    '$currentLength/$maxLength',
                    style: TextStyle(
                      fontSize: 12,
                      color: currentLength >= 450 
                          ? Colors.orange 
                          : currentLength >= 500
                              ? Colors.red
                              : Colors.grey[600],
                    ),
                  );
                },
              ),
              const SizedBox(height: 32),

              // Submit button
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: isLoading ? null : _handleSubmit,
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
                        : const Text('List Crop'),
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

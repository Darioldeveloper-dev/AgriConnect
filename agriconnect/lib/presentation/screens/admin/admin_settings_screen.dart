import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'admin_layout.dart';
import '../../../infrastructure/repositories/admin_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/responsive.dart';

/// Admin Settings Screen
/// Configure platform-wide settings
class AdminSettingsScreen extends ConsumerStatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  ConsumerState<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends ConsumerState<AdminSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;
  bool _isLoading = true;
  
  // Settings values
  int _listingExpiryDays = 30;
  double _maxImages = 5;
  bool _enableScamReports = true;
  bool _enableQualityReports = true;
  bool _enablePricingReports = true;
  bool _enableOtherReports = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final repo = AdminRepository(Supabase.instance.client);
      final settings = await repo.getSettings();
      
      if (mounted) {
        setState(() {
          _listingExpiryDays = settings['listing_expiry_days'] ?? 30;
          _maxImages = (settings['max_images'] ?? 5).toDouble();
          _enableScamReports = settings['enable_scam_reports'] ?? true;
          _enableQualityReports = settings['enable_quality_reports'] ?? true;
          _enablePricingReports = settings['enable_pricing_reports'] ?? true;
          _enableOtherReports = settings['enable_other_reports'] ?? true;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    if (_isLoading) {
      return AdminLayout(
        currentRoute: '/admin/settings',
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return AdminLayout(
      currentRoute: '/admin/settings',
      child: Container(
        color: Theme.of(context).colorScheme.surface,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(ResponsiveHelper.getPadding(screenWidth)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Platform Settings',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[900],
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Configure global platform behavior and policies',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Colors.grey[700],
                    ),
              ),
              const SizedBox(height: 32),
              
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    // Listing Settings Card
                    Container(
                padding: EdgeInsets.all(ResponsiveHelper.getPadding(screenWidth)),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(ResponsiveBreakpoints.borderRadiusMedium),
                  border: Border.all(color: Theme.of(context).dividerColor, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.settings, color: Theme.of(context).colorScheme.primary, size: ResponsiveBreakpoints.iconSizeStandard),
                        const SizedBox(width: 12),
                        Text(
                          'Listing Settings',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    
                    // Expiry Duration
                    Text(
                      'Default Listing Expiry Duration',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int>(
                      value: _listingExpiryDays,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(ResponsiveBreakpoints.borderRadiusSmall),
                        ),
                        helperText: 'Listings will automatically expire after this period',
                        helperMaxLines: 2,
                      ),
                      items: const [
                        DropdownMenuItem(value: 7, child: Text('7 Days')),
                        DropdownMenuItem(value: 14, child: Text('14 Days')),
                        DropdownMenuItem(value: 30, child: Text('30 Days (Recommended)')),
                        DropdownMenuItem(value: 60, child: Text('60 Days')),
                        DropdownMenuItem(value: 90, child: Text('90 Days')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _listingExpiryDays = value);
                        }
                      },
                    ),
                    const SizedBox(height: 24),
                    
                    // Max Images
                    Text(
                      'Maximum Images Per Listing: ${_maxImages.toInt()}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Slider(
                      value: _maxImages,
                      min: 1,
                      max: 10,
                      divisions: 9,
                      label: _maxImages.toInt().toString(),
                      onChanged: (value) {
                        setState(() => _maxImages = value);
                      },
                    ),
                    Text(
                      'Farmers can upload up to ${_maxImages.toInt()} images per crop listing',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey[600],
                          ),
                    ),
                  ],
                ),
              ),
                    const SizedBox(height: 24),

                    // Report Categories Card
                    Container(
                      padding: EdgeInsets.all(ResponsiveHelper.getPadding(screenWidth)),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(ResponsiveBreakpoints.borderRadiusMedium),
                        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.flag, color: Theme.of(context).colorScheme.error, size: ResponsiveBreakpoints.iconSizeStandard),
                              const SizedBox(width: 12),
                              Text(
                                'Report Categories',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Enable or disable specific report categories',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: 20),
                          
                          _buildReportToggle(
                            'Scam/Fraud Reports',
                            'Users can report suspected scams or fraudulent listings',
                            _enableScamReports,
                            (value) => setState(() => _enableScamReports = value),
                          ),
                          const Divider(height: 24),
                          _buildReportToggle(
                            'Quality Issues',
                            'Users can report poor quality or misrepresented products',
                            _enableQualityReports,
                            (value) => setState(() => _enableQualityReports = value),
                          ),
                          const Divider(height: 24),
                          _buildReportToggle(
                            'Pricing Concerns',
                            'Users can report unreasonable or manipulative pricing',
                            _enablePricingReports,
                            (value) => setState(() => _enablePricingReports = value),
                          ),
                          const Divider(height: 24),
                          _buildReportToggle(
                            'Other Issues',
                            'General catch-all for miscellaneous concerns',
                            _enableOtherReports,
                            (value) => setState(() => _enableOtherReports = value),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      height: ResponsiveBreakpoints.minTouchTarget,
                      child: FilledButton.icon(
                        onPressed: _isSaving ? null : _saveSettings,
                        icon: _isSaving 
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.save),
                        label: Text(_isSaving ? 'Saving...' : 'Save Settings'),
                        style: FilledButton.styleFrom(
                          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReportToggle(
    String title,
    String description,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                softWrap: true,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        SizedBox(
          height: ResponsiveBreakpoints.minTouchTarget,
          child: Switch(
            value: value,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final repo = AdminRepository(Supabase.instance.client);
      await repo.updateSettings({
        'listing_expiry_days': _listingExpiryDays,
        'max_images': _maxImages.toInt(),
        'enable_scam_reports': _enableScamReports,
        'enable_quality_reports': _enableQualityReports,
        'enable_pricing_reports': _enablePricingReports,
        'enable_other_reports': _enableOtherReports,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: const [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Text('Settings saved successfully'),
              ],
            ),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving settings: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }
}

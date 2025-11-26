import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Provider that checks if app is in maintenance mode
final maintenanceModeProvider = StreamProvider<MaintenanceStatus>((ref) {
  final supabase = Supabase.instance.client;
  
  // Listen to real-time changes in admin_settings
  final stream = supabase
      .from('admin_settings')
      .stream(primaryKey: ['id'])
      .map((data) {
        if (data.isEmpty) {
          return MaintenanceStatus(isEnabled: false, message: '');
        }
        
        final settings = data.first;
        return MaintenanceStatus(
          isEnabled: settings['maintenance_mode'] == true,
          message: settings['maintenance_message'] ?? 
                   'We are currently performing maintenance. Please check back soon!',
        );
      });
  
  return stream;
});

/// Provider to fetch initial maintenance status
final maintenanceStatusProvider = FutureProvider<MaintenanceStatus>((ref) async {
  final supabase = Supabase.instance.client;
  
  try {
    final response = await supabase
        .from('admin_settings')
        .select('maintenance_mode, maintenance_message')
        .limit(1)
        .maybeSingle();
    
    if (response == null) {
      return MaintenanceStatus(isEnabled: false, message: '');
    }
    
    return MaintenanceStatus(
      isEnabled: response['maintenance_mode'] == true,
      message: response['maintenance_message'] ?? 
               'We are currently performing maintenance. Please check back soon!',
    );
  } catch (e) {
    // If table doesn't exist or error occurs, assume no maintenance
    return MaintenanceStatus(isEnabled: false, message: '');
  }
});

/// Maintenance status data class
class MaintenanceStatus {
  final bool isEnabled;
  final String message;

  MaintenanceStatus({
    required this.isEnabled,
    required this.message,
  });
}

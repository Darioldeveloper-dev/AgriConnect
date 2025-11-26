import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Help and FAQ Screen
/// Provides users with guidance and answers to common questions
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Help & FAQ'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Quick Actions
          _buildQuickActions(context),
          const SizedBox(height: 24),

          // FAQ Section
          _buildSectionHeader(context, 'Frequently Asked Questions'),
          const SizedBox(height: 12),
          
          _buildFAQItem(
            context,
            'How do I create a listing?',
            'Tap the + button on the home screen, fill in the crop details including name, price, quantity, and photos, then publish.',
          ),
          _buildFAQItem(
            context,
            'How do I contact a farmer?',
            'Tap on any listing to view details, then click the "Contact Farmer" button to message them via WhatsApp.',
          ),
          _buildFAQItem(
            context,
            'How do I save listings?',
            'Tap the heart icon on any crop card to save it. View your saved listings from the "Saved" tab.',
          ),
          _buildFAQItem(
            context,
            'How long do listings stay active?',
            'Listings expire after 30 days. You can renew or edit them anytime from "My Listings".',
          ),
          _buildFAQItem(
            context,
            'Can I negotiate prices?',
            'Yes! If a listing shows "NEGOTIABLE", you can discuss prices directly with the farmer via WhatsApp.',
          ),
          _buildFAQItem(
            context,
            'How do I search for specific crops?',
            'Use the search bar on the home screen to find crops by name. You can also filter by category, location, and price range.',
          ),
          _buildFAQItem(
            context,
            'What payment methods are supported?',
            'AgriConnect is a marketplace platform. Payment arrangements are made directly between buyers and farmers.',
          ),
          _buildFAQItem(
            context,
            'How do I change my location?',
            'Go to Settings → Account Security → Edit Profile, then update your county and sub-county.',
          ),
          _buildFAQItem(
            context,
            'Can I delete my account?',
            'Yes, go to Settings → Account Security → Delete Account. Note: This action is permanent after 30 days.',
          ),
          _buildFAQItem(
            context,
            'How do I switch between buyer and farmer modes?',
            'Tap your profile picture or name in the top bar, then select "Switch to [Mode]".',
          ),

          const SizedBox(height: 24),

          // Getting Started Guide
          _buildSectionHeader(context, 'Getting Started'),
          const SizedBox(height: 12),
          
          _buildGuideStep(
            context,
            1,
            'Create Your Profile',
            'Add your name, location, and phone number so buyers/farmers can reach you.',
          ),
          _buildGuideStep(
            context,
            2,
            'Browse or List Crops',
            'Buyers: Search for crops near you. Farmers: Create listings with photos and details.',
          ),
          _buildGuideStep(
            context,
            3,
            'Connect Directly',
            'Use WhatsApp to negotiate prices, arrange pickup, and complete transactions.',
          ),

          const SizedBox(height: 24),

          // Contact Support
          _buildSectionHeader(context, 'Need More Help?'),
          const SizedBox(height: 12),
          
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.support_agent, size: 48, color: Color(0xFF10B981)),
                  const SizedBox(height: 12),
                  const Text(
                    'Contact Support',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Our team is here to help with any questions or issues.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _launchWhatsApp('+254712345678'),
                    icon: const Icon(Icons.chat),
                    label: const Text('WhatsApp Support'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF25D366),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Quick Actions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildQuickActionButton(
                    context,
                    Icons.video_library,
                    'Video Tutorials',
                    () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Coming soon!')),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildQuickActionButton(
                    context,
                    Icons.description,
                    'User Guide',
                    () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Coming soon!')),
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionButton(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return OutlinedButton(
      onPressed: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
    );
  }

  Widget _buildFAQItem(
    BuildContext context,
    String question,
    String answer,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        title: Text(
          question,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              answer,
              style: TextStyle(color: Colors.grey[700], height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuideStep(
    BuildContext context,
    int step,
    String title,
    String description,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF10B981),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: Text(
                  '$step',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _launchWhatsApp(String phone) async {
    final url = Uri.parse('https://wa.me/${phone.replaceAll('+', '')}?text=Hi%2C%20I%20need%20help%20with%20AgriConnect');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }
}

# AgriConnect - Flutter Application

Agricultural marketplace connecting farmers with buyers across Kenya.

## 🚀 Status: PRODUCTION READY

This Flutter application is production-ready with global market standard features including crash reporting, network resilience, session management, and comprehensive error handling.

## ✨ Key Features

### User Features
- 🌾 Browse crops by county (no GPS needed)
- 💬 Real-time messaging between farmers and buyers
- 📸 Multi-image crop listings with compression
- ⭐ Save favorite listings
- 🔐 Secure authentication with Remember Me & session timeout
- 🔍 Advanced search & filtering
- 📊 Infinite scroll pagination with pull-to-refresh

### Production Infrastructure
- 🛡️ **Crash Reporting** - Sentry integration for production monitoring
- 🔄 **Network Handling** - Automatic retry, exponential backoff, offline detection
- ⚠️ **Error Boundaries** - Graceful error recovery with user-friendly messages
- 📊 **Analytics** - Comprehensive event tracking
- 🔐 **Session Management** - Industry-standard timeouts (30 min / 30 days)
- 📱 **Responsive Design** - Mobile, tablet, desktop optimized

### Admin Features
- 👥 User management (warn, suspend, ban)
- 📝 Listing moderation with admin notes
- ⭐ Featured listings promotion
- 📊 Dashboard with analytics
- 🚨 Report management

## 🛠️ Tech Stack

- **Flutter 3.0+** - Cross-platform UI framework
- **Riverpod 2.4.9** - State management with code generation
- **Supabase** - Backend (PostgreSQL, Auth, Storage, Realtime)
- **GoRouter 14.0+** - Type-safe navigation with auth guards
- **Material 3** - Modern design system
- **Sentry Flutter** - Crash reporting & monitoring
- **Dio** - HTTP client with interceptors

## 🚀 Quick Start

### Prerequisites
- Flutter SDK 3.0+ installed
- Chrome browser (for web development)
- Supabase account (backend already configured)

### Installation

```bash
# Install dependencies
flutter pub get

# Generate code
flutter pub run build_runner build --delete-conflicting-outputs

# Run on Chrome
flutter run -d chrome

# Or run on connected device/emulator
flutter run
```

### Configuration

Create `.env` file in this directory (optional for crash reporting):
```env
SENTRY_DSN=your_sentry_dsn_here
```

## 📁 Project Structure

```
lib/
├── main.dart                           # App entry point with lifecycle monitoring
├── core/
│   ├── constants/                      # App constants & breakpoints
│   ├── error/                          # Error boundaries & handlers
│   ├── services/                       # Crash reporting, network, analytics, session
│   ├── theme/                          # Material 3 theme configuration
│   └── utils/                          # Validators, formatters, helpers
├── domain/
│   ├── entities/                       # Business models (User, Crop, Message, etc.)
│   └── repositories/                   # Repository interfaces
├── application/
│   ├── notifiers/                      # Riverpod state notifiers
│   └── providers/                      # Riverpod providers
├── infrastructure/
│   ├── repositories/                   # Repository implementations
│   └── services/                       # Supabase service wrapper
└── presentation/
    ├── router/                         # GoRouter configuration with guards
    ├── screens/                        # All application screens
    └── widgets/                        # Reusable UI components
```

## 🔐 Authentication & Session Management

- **Email/Password** authentication with email verification
- **Remember Me** checkbox (30-day persistence vs 30-minute timeout)
- **Session timeout** with automatic logout
- **Activity tracking** to extend sessions during active use
- **Password reset** via email link
- **Password strength** indicator on registration

See `../AUTH_FLOW_ENHANCED.md` for complete details.

## 🧪 Testing

See `../TESTING_CHECKLIST.md` for comprehensive testing scenarios.

## 📦 Building for Production

```bash
# Web
flutter build web --release

# Android
flutter build apk --release

# With Sentry crash reporting
flutter build apk --release --dart-define=SENTRY_DSN=your_sentry_dsn

# iOS (requires macOS)
flutter build ios --release
```

## 📚 Documentation

- **[PRODUCTION_LAUNCH_SUMMARY.md](../PRODUCTION_LAUNCH_SUMMARY.md)** - Complete production guide
- **[AUTH_FLOW_ENHANCED.md](../AUTH_FLOW_ENHANCED.md)** - Authentication documentation
- **[SESSION_MANAGEMENT_GUIDE.md](../SESSION_MANAGEMENT_GUIDE.md)** - Session features reference
- **[TESTING_CHECKLIST.md](../TESTING_CHECKLIST.md)** - Pre-release testing guide

## 🐛 Troubleshooting

### Build Errors
```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
```

### Session Issues
See `../SESSION_MANAGEMENT_GUIDE.md` for session troubleshooting.

## 📞 Support

For issues or questions, see the main project README at `../README.md`

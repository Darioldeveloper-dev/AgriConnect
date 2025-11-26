# 🌾 AgriConnect

**A Flutter-based marketplace connecting farmers directly with buyers in Kenya**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)](https://flutter.dev)
[![Supabase](https://img.shields.io/badge/Supabase-Backend-3ECF8E?logo=supabase)](https://supabase.com)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

---

## 📱 Overview

AgriConnect is a mobile marketplace platform designed to eliminate middlemen and enable direct transactions between Kenyan farmers and buyers. Built with Flutter and powered by Supabase, it provides a seamless experience for listing, discovering, and trading agricultural produce.

### ✨ Key Features

- **🔐 Role-Based Authentication**: Separate workflows for Farmers, Buyers, and Admins
- **📸 Image-First Listings**: Multi-image support with optimized storage
- **💬 Real-Time Messaging**: In-app chat between buyers and farmers
- **🔍 Smart Search & Filters**: Category-based browsing with location filters
- **📍 Location Integration**: County-based listings for local trade
- **⚡ Offline Support**: Draft management and cached data
- **🎨 Material Design 3**: Modern, accessible UI with dark mode support
- **👨‍💼 Admin Dashboard**: Content moderation and platform management

---

## 🛠️ Tech Stack

### Frontend
- **Framework**: Flutter 3.x (Dart)
- **State Management**: Riverpod 2.6.1
- **Routing**: GoRouter 12.1.3
- **UI**: Material Design 3

### Backend
- **Database**: Supabase (PostgreSQL)
- **Authentication**: Supabase Auth with Row Level Security (RLS)
- **Storage**: Supabase Storage (Image uploads)
- **Real-time**: Supabase Realtime (Messaging)

### Architecture
- **Pattern**: Clean Architecture with Domain-Driven Design (DDD)
- **Layers**:
  - `presentation/` - UI screens and widgets
  - `application/` - State management (Riverpod providers)
  - `domain/` - Business entities and use cases
  - `infrastructure/` - External services (Supabase, storage)
  - `core/` - Utilities, constants, error handling

---

## 🚀 Getting Started

### Prerequisites

- **Flutter SDK**: 3.0.0 or higher ([Install Flutter](https://docs.flutter.dev/get-started/install))
- **Dart**: 3.0.0+
- **Android Studio** / **VS Code** with Flutter extensions
- **Supabase Account**: [Sign up here](https://supabase.com)

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/YOUR_USERNAME/AgriConnect.git
   cd AgriConnect
   ```

2. **Install dependencies**
   ```bash
   cd agriconnect
   flutter pub get
   ```

3. **Set up Supabase**
   - Create a new project at [Supabase Dashboard](https://app.supabase.com)
   - Run migrations from `supabase/migrations/` in SQL Editor
   - Configure Storage buckets (see `supabase/docs/`)

4. **Configure environment variables**
   
   Create `agriconnect/lib/core/config/supabase_config.dart`:
   ```dart
   class SupabaseConfig {
     static const String supabaseUrl = 'YOUR_SUPABASE_URL';
     static const String supabaseAnonKey = 'YOUR_ANON_KEY';
   }
   ```

5. **Run the app**
   ```bash
   flutter run
   ```

### Build Release APK

```bash
cd agriconnect
flutter build apk --release
```

APK location: `build/app/outputs/flutter-apk/app-release.apk`

---

## 📂 Project Structure

```
AgriConnect/
├── agriconnect/                 # Flutter app
│   ├── lib/
│   │   ├── main.dart           # Entry point
│   │   ├── core/               # Core utilities
│   │   ├── domain/             # Business logic
│   │   ├── infrastructure/     # External services
│   │   ├── application/        # State management
│   │   └── presentation/       # UI screens & widgets
│   ├── assets/                 # Images, fonts, legal docs
│   └── android/                # Android native code
├── supabase/                   # Database schema & migrations
│   ├── migrations/             # SQL migration files
│   └── docs/                   # API documentation
├── scripts/                    # Deployment & utility scripts
└── AgriConnect-ProjectDocs/    # Planning & design docs
```

---

## 🔑 Key Screens

| Screen | Description |
|--------|-------------|
| **Home** | Browse available crops with filters and search |
| **Listing Details** | View crop details, images, farmer info |
| **Create Listing** | Multi-step form for farmers to list produce |
| **Messages** | Real-time chat conversations |
| **Profile** | User profile management and settings |
| **Admin Dashboard** | Content moderation and user management |

---

## 🗃️ Database Schema

### Core Tables
- `profiles` - User accounts (farmers, buyers, admins)
- `crops` - Crop listings with pricing and availability
- `crop_images` - Image storage references
- `conversations` - Message threads
- `messages` - Chat messages

### Security
- **Row Level Security (RLS)** enabled on all tables
- **Role-based policies** for access control
- **Admin override policies** for moderation

See `supabase/migrations/` for full schema details.

---

## 🧪 Testing

```bash
# Run all tests
flutter test

# Run with coverage
flutter test --coverage
```

---

## 📜 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 🤝 Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

---

## 📧 Contact

**Project Maintainer**: [Your Name]  
**Email**: your.email@example.com  
**Project Link**: [https://github.com/YOUR_USERNAME/AgriConnect](https://github.com/YOUR_USERNAME/AgriConnect)

---

## 🙏 Acknowledgments

- [Flutter Team](https://flutter.dev) for the amazing framework
- [Supabase](https://supabase.com) for the powerful backend platform
- [Material Design](https://m3.material.io/) for design guidelines
- All contributors who helped improve this project

---

**Built with ❤️ for Kenyan Farmers**

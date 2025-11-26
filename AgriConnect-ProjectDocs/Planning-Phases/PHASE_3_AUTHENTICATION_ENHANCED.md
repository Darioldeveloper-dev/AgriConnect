# 🔐 PHASE 3: AUTHENTICATION SYSTEM (ENHANCED)

**🎯 Status:** Enhanced for Flutter + Supabase  
**📅 Updated:** November 19, 2025  
**🔑 Auth Provider:** Supabase Auth (Built-in)  
**✨ Features:** Email/Password + Session Persistence  

---

## ✅ WHAT'S DIFFERENT FROM ORIGINAL

| Original (Android) | Enhanced (Flutter) |
|-------------------|-------------------|
| Custom auth logic | **Supabase Auth SDK** |
| Manual session handling | **Automatic JWT refresh** |
| SharedPreferences tokens | **Encrypted secure storage** |
| Activity-based navigation | **GoRouter auto-redirect** |
| Role in auth | **Role in profile table** |

---

## 🎯 PHASE 3 OVERVIEW

**What We're Building:**

1. ✅ **Login Screen** - Email/password authentication
2. ✅ **Register Screen** - Account creation with role selection
3. ✅ **Splash Screen** - Session check and auto-login
4. ✅ **Auth State Management** - Riverpod providers
5. ✅ **Session Persistence** - Automatic token refresh
6. ✅ **Auth Guards** - Protect routes
7. ✅ **Logout** - Clean session termination

**Core Features:**
- Email/password login (no OAuth needed)
- User registration with profile creation
- Role selection (Farmer/Buyer)
- Remember me (auto-login)
- Session persistence across app restarts
- Secure token storage
- Password validation
- Error handling

---

## 🏗️ ARCHITECTURE

### **Auth Flow:**

```
User Opens App
  ↓
SplashScreen checks authState
  ↓
  ├─→ Logged In? → MainScreen
  └─→ Not Logged In? → LoginScreen
        ↓
        Login/Register
        ↓
        Supabase Auth validates
        ↓
        On Success:
        1. Auth session created
        2. Profile created/loaded
        3. Navigate to MainScreen
```

### **File Structure:**

```
lib/
├── presentation/
│   └── screens/
│       └── auth/
│           ├── splash_screen.dart       # Initial screen
│           ├── login_screen.dart        # Email/password login
│           ├── register_screen.dart     # Account creation
│           └── widgets/
│               ├── auth_text_field.dart # Custom input
│               └── role_selector.dart   # Farmer/Buyer toggle
│
├── application/
│   ├── notifiers/
│   │   └── auth_notifier.dart          # Auth state logic
│   └── providers/
│       └── auth_provider.dart          # Riverpod providers
│
├── infrastructure/
│   ├── repositories/
│   │   └── auth_repository_impl.dart   # Supabase Auth calls
│   └── services/
│       └── auth_service.dart           # Session management
│
└── domain/
    ├── entities/
    │   └── user.dart                    # User entity
    └── repositories/
        └── auth_repository.dart         # Interface
```

---

## 🔑 SUPABASE AUTH SETUP

### **How Supabase Auth Works:**

1. **User signs up** → Creates record in `auth.users` table
2. **Supabase generates** → JWT access token + refresh token
3. **App stores tokens** → Secure encrypted storage
4. **Every API call** → Includes `Authorization: Bearer TOKEN`
5. **Token expires** → Auto-refreshes using refresh token
6. **User logs out** → Tokens invalidated

### **Benefits:**
- ✅ No custom backend needed
- ✅ JWT tokens (industry standard)
- ✅ Automatic token refresh
- ✅ RLS policies use auth.uid()
- ✅ Email verification (optional)
- ✅ Password reset (built-in)

### **Configuration:**

```dart
// main.dart
await Supabase.initialize(
  url: 'https://your-project.supabase.co',
  anonKey: 'your-anon-key',
  authOptions: FlutterAuthClientOptions(
    authFlowType: AuthFlowType.pkce,  // Secure flow
    autoRefreshToken: true,            // Auto-refresh
    persistSession: true,              // Remember login
  ),
);
```

---

## 📱 SCREEN SPECIFICATIONS

### **1. SPLASH SCREEN**

**Purpose:** Check auth state on app launch

**UI:**
```
┌─────────────────────────┐
│                         │
│    [AgriConnect Logo]   │
│                         │
│   "Connecting Farmers"  │
│   "with Fresh Produce"  │
│                         │
│   [Loading Indicator]   │
│                         │
└─────────────────────────┘
```

**Logic:**
```dart
class SplashScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(authStateProvider, (_, authState) {
      authState.when(
        data: (session) {
          if (session != null) {
            // User logged in → Load profile → Go to Main
            context.go('/');
          } else {
            // Not logged in → Go to Login
            context.go('/auth/login');
          }
        },
        loading: () {}, // Stay on splash
        error: (e, _) => context.go('/auth/login'),
      );
    });
    
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
```

**Duration:** 1-2 seconds max

---

### **2. LOGIN SCREEN**

**Purpose:** Authenticate existing users

**UI Layout:**

```
┌──────────────────────────────┐
│  [<] Login                   │ ← AppBar
├──────────────────────────────┤
│                              │
│  [Logo/Illustration]         │
│                              │
│  Welcome Back!               │ ← Title
│  Login to continue           │ ← Subtitle
│                              │
│  Email                       │
│  ┌────────────────────────┐ │
│  │ user@example.com       │ │
│  └────────────────────────┘ │
│                              │
│  Password                    │
│  ┌────────────────────────┐ │
│  │ ••••••••          [👁] │ │ ← Show/hide
│  └────────────────────────┘ │
│                              │
│  [ ] Remember me             │ ← Checkbox
│                              │
│  [    Login Button    ]      │ ← Primary action
│                              │
│  Forgot password?            │ ← Link
│                              │
│  ───────── OR ────────       │
│                              │
│  Don't have an account?      │
│  Register                    │ ← Link to register
│                              │
└──────────────────────────────┘
```

**Form Fields:**

1. **Email Input**
   - Type: email
   - Validation: Valid email format
   - Error: "Please enter a valid email"

2. **Password Input**
   - Type: password (obscured)
   - Show/hide toggle (eye icon)
   - Validation: Not empty
   - Error: "Password is required"

3. **Remember Me Checkbox**
   - Saves session (default: true)

**Business Rules:**

✅ Both fields required  
✅ Email must be valid format  
✅ Password minimum 6 characters (Supabase default)  
✅ Show loading state while authenticating  
✅ Disable button during loading  
✅ Show error messages inline  

**Error Handling:**

| Error | Message |
|-------|---------|
| Invalid credentials | "Invalid email or password" |
| Network error | "No internet connection" |
| User not found | "Account not found. Sign up?" |
| Too many requests | "Too many attempts. Try later." |

**Implementation:**

```dart
class LoginScreen extends ConsumerStatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _rememberMe = true;

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);
    
    try {
      await ref.read(authNotifierProvider.notifier).login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      
      // Navigation handled by GoRouter redirect
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Login')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.all(16),
          children: [
            // Logo
            Image.asset('assets/logo.png', height: 100),
            SizedBox(height: 24),
            
            // Title
            Text('Welcome Back!', style: Theme.of(context).textTheme.headlineMedium),
            Text('Login to continue', style: Theme.of(context).textTheme.bodyMedium),
            SizedBox(height: 32),
            
            // Email
            AppTextField(
              label: 'Email',
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              validator: Validators.email,
            ),
            SizedBox(height: 16),
            
            // Password
            AppTextField(
              label: 'Password',
              controller: _passwordController,
              obscureText: true,
              validator: Validators.required,
            ),
            SizedBox(height: 24),
            
            // Login Button
            AppButton(
              text: 'Login',
              onPressed: _login,
              isLoading: _isLoading,
            ),
            
            // Register Link
            TextButton(
              onPressed: () => context.push('/auth/register'),
              child: Text('Don\'t have an account? Register'),
            ),
          ],
        ),
      ),
    );
  }
}
```

---

### **3. REGISTER SCREEN**

**Purpose:** Create new user accounts

**UI Layout:**

```
┌──────────────────────────────┐
│  [<] Create Account          │ ← AppBar
├──────────────────────────────┤
│                              │
│  Join AgriConnect            │ ← Title
│  Start buying or selling     │ ← Subtitle
│                              │
│  Full Name *                 │
│  ┌────────────────────────┐ │
│  │ John Doe               │ │
│  └────────────────────────┘ │
│                              │
│  Email *                     │
│  ┌────────────────────────┐ │
│  │ john@example.com       │ │
│  └────────────────────────┘ │
│                              │
│  Phone (Optional)            │
│  ┌────────────────────────┐ │
│  │ +254 712 345 678       │ │
│  └────────────────────────┘ │
│                              │
│  Password *                  │
│  ┌────────────────────────┐ │
│  │ ••••••••          [👁] │ │
│  └────────────────────────┘ │
│  [Strength: Weak]            │ ← Password strength
│                              │
│  Confirm Password *          │
│  ┌────────────────────────┐ │
│  │ ••••••••               │ │
│  └────────────────────────┘ │
│                              │
│  I am a: *                   │
│  ┌──────────┐ ┌──────────┐ │
│  │ 🌾 Farmer │ │ 🛒 Buyer  │ │ ← Toggle
│  └──────────┘ └──────────┘ │
│                              │
│  County *                    │
│  ┌────────────────────────┐ │
│  │ Select County      [▼] │ │ ← Dropdown
│  └────────────────────────┘ │
│                              │
│  [   Create Account   ]      │ ← Primary action
│                              │
│  Already have an account?    │
│  Login                       │ ← Link
│                              │
└──────────────────────────────┘
```

**Form Fields:**

1. **Name** (Required)
   - Min 2 chars, max 50 chars
   - Letters, spaces, hyphens only
   - Error: "Name must be 2-50 characters"

2. **Email** (Required)
   - Valid email format
   - Must be unique (checked by Supabase)
   - Error: "Email already in use"

3. **Phone** (Optional)
   - Kenya format: +254XXXXXXXXX
   - Auto-format as user types
   - Error: "Invalid phone format"

4. **Password** (Required)
   - Min 6 characters (Supabase default)
   - Strength indicator: Weak/Medium/Strong
   - Show/hide toggle
   - Error: "Password must be at least 6 characters"

5. **Confirm Password** (Required)
   - Must match password
   - Error: "Passwords don't match"

6. **Role** (Required)
   - Toggle: Farmer OR Buyer
   - Default: Buyer
   - Visual: Card-style toggles with icons

7. **County** (Required)
   - Dropdown: 47 Kenya counties
   - Searchable
   - Error: "Please select a county"

**Password Strength Calculation:**

```dart
enum PasswordStrength { weak, medium, strong }

PasswordStrength calculateStrength(String password) {
  if (password.length < 6) return PasswordStrength.weak;
  if (password.length < 10) return PasswordStrength.medium;
  
  final hasUpper = password.contains(RegExp(r'[A-Z]'));
  final hasLower = password.contains(RegExp(r'[a-z]'));
  final hasDigit = password.contains(RegExp(r'[0-9]'));
  final hasSpecial = password.contains(RegExp(r'[!@#$%^&*]'));
  
  if (hasUpper && hasLower && hasDigit && hasSpecial) {
    return PasswordStrength.strong;
  }
  
  return PasswordStrength.medium;
}
```

**Business Rules:**

✅ All required fields must be filled  
✅ Email must be unique (enforced by Supabase)  
✅ Password must match confirm password  
✅ Role must be selected  
✅ Phone format validated if provided  
✅ Create auth user THEN profile (2-step process)  
✅ On success, auto-login and navigate to Main  

**Registration Flow:**

```dart
Future<void> register({
  required String name,
  required String email,
  String? phone,
  required String password,
  required UserRole role,
  required String county,
}) async {
  // Step 1: Create auth user
  final authResponse = await supabase.auth.signUp(
    email: email,
    password: password,
    data: {'name': name}, // Metadata
  );
  
  if (authResponse.user == null) {
    throw 'Registration failed';
  }
  
  // Step 2: Create profile
  await supabase.from('profiles').insert({
    'id': authResponse.user!.id,
    'email': email,
    'name': name,
    'phone': phone,
    'role': role.name, // 'farmer' or 'buyer'
    'location_county': county,
  });
  
  // Step 3: Auto-login (already logged in after signUp)
  // GoRouter will redirect to MainScreen
}
```

**Error Handling:**

| Error | Message |
|-------|---------|
| Email exists | "Email already in use" |
| Weak password | "Password is too weak" |
| Network error | "No internet connection" |
| Server error | "Registration failed. Try again." |

---

## 🔐 AUTH STATE MANAGEMENT

### **Riverpod Providers:**

```dart
// application/providers/auth_provider.dart

// Current auth session (from Supabase)
final authStateProvider = StreamProvider<Session?>((ref) {
  return supabase.auth.onAuthStateChange.map((data) => data.session);
});

// Current user entity
final currentUserProvider = FutureProvider<User?>((ref) async {
  final session = await ref.watch(authStateProvider.future);
  if (session == null) return null;
  
  // Fetch profile from database
  final profile = await supabase
    .from('profiles')
    .select()
    .eq('id', session.user.id)
    .single();
  
  return User.fromJson(profile);
});

// Auth notifier (actions)
final authNotifierProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});
```

### **Auth Notifier:**

```dart
// application/notifiers/auth_notifier.dart

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this.ref) : super(AuthState.initial());
  
  final Ref ref;
  
  // Login
  Future<void> login({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      final response = await supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      
      if (response.session == null) {
        throw 'Login failed';
      }
      
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }
  
  // Register
  Future<void> register({
    required String name,
    required String email,
    String? phone,
    required String password,
    required UserRole role,
    required String county,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      // Create auth user
      final authResponse = await supabase.auth.signUp(
        email: email,
        password: password,
        data: {'name': name},
      );
      
      if (authResponse.user == null) {
        throw 'Registration failed';
      }
      
      // Create profile
      await supabase.from('profiles').insert({
        'id': authResponse.user!.id,
        'email': email,
        'name': name,
        'phone': phone,
        'role': role.name,
        'location_county': county,
      });
      
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }
  
  // Logout
  Future<void> logout() async {
    await supabase.auth.signOut();
    state = AuthState.initial();
  }
}

// Auth state model
class AuthState {
  final bool isLoading;
  final String? error;
  
  AuthState({required this.isLoading, this.error});
  
  factory AuthState.initial() => AuthState(isLoading: false);
  
  AuthState copyWith({bool? isLoading, String? error}) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}
```

---

## 🔒 SESSION PERSISTENCE

### **Automatic Session Management:**

Supabase Auth handles this automatically!

```dart
// In main.dart - Initialize with persistence
await Supabase.initialize(
  url: supabaseUrl,
  anonKey: supabaseAnonKey,
  authOptions: FlutterAuthClientOptions(
    persistSession: true,  // ← Key setting
    autoRefreshToken: true,
  ),
);
```

**How It Works:**

1. User logs in → Supabase stores tokens in secure storage
2. App closes → Tokens remain stored
3. App reopens → Supabase auto-loads tokens
4. Token expired? → Supabase auto-refreshes using refresh token
5. User stays logged in!

**Storage Location:**
- **iOS:** Keychain (encrypted)
- **Android:** EncryptedSharedPreferences (AES)
- **Web:** LocalStorage (less secure, but standard)

**Benefits:**
✅ Zero manual code needed  
✅ Automatic token refresh  
✅ Secure encrypted storage  
✅ Works across app restarts  
✅ Handles edge cases (expired tokens, etc.)  

---

## 🛡️ VALIDATION RULES

### **Validators:**

```dart
// core/utils/validators.dart

class Validators {
  // Email validation
  static String? email(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value)) {
      return 'Please enter a valid email';
    }
    return null;
  }
  
  // Required field
  static String? required(String? value, {String? fieldName}) {
    if (value == null || value.trim().isEmpty) {
      return '${fieldName ?? 'This field'} is required';
    }
    return null;
  }
  
  // Name validation
  static String? name(String? value) {
    if (value == null || value.isEmpty) {
      return 'Name is required';
    }
    if (value.length < 2 || value.length > 50) {
      return 'Name must be 2-50 characters';
    }
    final nameRegex = RegExp(r'^[a-zA-Z\s\-]+$');
    if (!nameRegex.hasMatch(value)) {
      return 'Name can only contain letters, spaces, and hyphens';
    }
    return null;
  }
  
  // Phone validation (Kenya)
  static String? phone(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Optional field
    }
    final phoneRegex = RegExp(r'^\+254[17]\d{8}$');
    if (!phoneRegex.hasMatch(value)) {
      return 'Invalid phone format. Use +254XXXXXXXXX';
    }
    return null;
  }
  
  // Password validation
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }
  
  // Confirm password
  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != password) {
      return 'Passwords don\'t match';
    }
    return null;
  }
}
```

---

## ✅ SUCCESS CRITERIA

At the end of Phase 3:

✅ Users can register with email/password  
✅ Users can login with credentials  
✅ Users can logout  
✅ Sessions persist across app restarts  
✅ Auth state syncs with Supabase  
✅ GoRouter redirects work (login → main, main → login)  
✅ Profile created on registration  
✅ Role stored in profile  
✅ County stored in profile  
✅ Validation works on all fields  
✅ Error messages display correctly  
✅ Loading states show during auth  

---

## 📊 PHASE 3 DELIVERABLES

**Screens:**
- ✅ SplashScreen (auth check)
- ✅ LoginScreen (email/password)
- ✅ RegisterScreen (account creation)

**State Management:**
- ✅ authStateProvider (session stream)
- ✅ currentUserProvider (user entity)
- ✅ authNotifierProvider (actions)

**Business Logic:**
- ✅ Login logic
- ✅ Register logic (2-step: auth + profile)
- ✅ Logout logic
- ✅ Session persistence
- ✅ Auto token refresh

**Validation:**
- ✅ Email validator
- ✅ Password validator
- ✅ Name validator
- ✅ Phone validator
- ✅ Confirm password validator

**UI Components:**
- ✅ Auth text fields
- ✅ Role selector widget
- ✅ County dropdown
- ✅ Password strength indicator

---

## 🚀 NEXT STEPS

**Phase 3 Complete!** Authentication is working.

**Ready for Phase 4:**
→ Browse & Discovery
→ Fetch crops from Supabase
→ Display in grid
→ Search and filter by county
→ Save/unsave crops

---

**Status:** ✅ ENHANCED & APPROVED  
**Auth Method:** Supabase Auth (Email/Password)  
**Session:** Auto-persisted + Auto-refreshed  
**Security:** Encrypted storage  
**Quality:** Production-ready  

**Let's build!** 🚀

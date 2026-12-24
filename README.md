# Water Quality Monitoring App 💧

A Flutter-based mobile application for reporting and monitoring water quality issues. Designed for both **Reporters (Users)** and **Healthcare Workers (Admins)** with full offline functionality.

## 📱 Overview

This app enables community reporters to submit water quality reports with location data and voice input, while healthcare workers can monitor submissions, manage users, and collect sample data. All data is stored locally on the device, ensuring the app works completely offline.

## Demo web build

**Hosted demo:** [water-quality-monitor.appwrite.network](https://water-quality-monitor.appwrite.network) — credential-free demo build running in the browser.

For screenshots, design review, or a credential-free walkthrough, build the explicit demo mode:

```bash
flutter build web --dart-define=WATER_DEMO=true
```

The demo build seeds two local accounts — `demo@water.local` for the reporter role and `admin@water.local` for the healthcare-worker role. Both use the password `demo123`. Demo data remains local to the browser/device; leave `WATER_DEMO` unset for normal registration and authentication. If demo data is erased through the workspace control, automatic seeding pauses until the reviewer explicitly chooses **Restore demo data** on the login screen.

## Field-evidence interface

The current interface uses a water-specific field-evidence design system instead of the default Flutter blue/orange scaffold: deep hydrology-panel surfaces, aqua reporter actions, amber officer-review actions, contour-map artwork, operational proof chips and high-contrast dark form controls. The reporter and health-officer workspaces share the same visual language while keeping their roles visually distinct. Compact mobile and landscape layouts keep the workflow scrollable without horizontal overflow.

## ✨ Features

### 🔐 Authentication & User Management
- ✅ Role-based registration (User/Reporter and Admin/Healthcare Worker)
- ✅ Device-local email/password login using salted one-way PBKDF2 verifiers rather than readable stored passwords
- ✅ Role-specific fields during registration:
  - **Users**: Age, Address, Phone Number
  - **Admins**: Terms & Conditions acceptance
- ✅ Route-local in-memory session state without a persistent current-user key
- ✅ Scoped erase-my-data control with exact confirmation in reporter/officer workspaces
- ✅ Secure logout with navigation reset

### 👤 User/Reporter Features
- ✅ **Offline-first field reporting** with an always-visible local-storage banner
- ✅ **Structured water-quality reports**:
  - Source type selection (community tap, school well, river edge, home storage)
  - Low/medium/high urgency tagging
  - Location input (manual or GPS auto-fetch)
  - Phone number field pre-filled from the reporter profile
  - Multi-line observations with **Speech-to-Text** 🎤
- ✅ **Local report history**: reporters can see every offline submission and its review status
- ✅ **Scoped local erasure**: a workspace action removes only the signed-in identity's account-linked evidence while preserving other users' records
- ✅ **Demo review helpers**: explicit `WATER_DEMO` builds fill a deterministic GPS fix and demo voice transcript without changing normal production behavior
- ✅ Hydrology-inspired field-evidence theming with aqua reporter actions

### 👨‍⚕️ Admin/Healthcare Worker Features
- ✅ **Operational dashboard** with reporter, report, needs-action and resolved counts
- ✅ **Shared offline review queue** reading the same device-local reports written by reporters
- ✅ **Workflow filters** for all, new, investigating and resolved reports
- ✅ **Status actions**: start investigation, mark resolved, or reopen a report
- ✅ **Evidence-rich report cards** with source type, urgency, reporter contact, location, timestamps and observations
- ✅ Amber officer-review accents inside the same hydrology design system

### 🎤 Speech & Location Features
- ✅ **Speech-to-Text Integration**:
  - Voice input for water quality data
  - Real-time transcription
  - Visual feedback (mic icon changes)
  - Graceful handling when not available
- ✅ **GPS Location Services**:
  - Auto-fetch current location
  - Permission request flow
  - Manual location entry option
  - Location service status checking

### 💾 Data Storage
- ✅ **Offline-First Architecture**:
  - All data stored locally using SharedPreferences
  - No backend or internet connection required
  - Data persists across app restarts
- ✅ **Structured Data Models**:
  - Users with role-specific fields
  - Messages with timestamp and metadata
  - Reports with location and content
  - Samples (structure ready for enhancement)
- ⚠️ **Demo security boundary**:
  - Passwords are stored only as salted PBKDF2-HMAC-SHA256 verifiers, with unique random salts and legacy plaintext migration at startup or successful sign-in.
  - Signing in does not write a persistent current-user profile; the open route owns session state in memory and startup removes legacy current-user residue.
  - Scoped erasure removes the signed-in identity's account, linked water reports/direct messages, legacy report rows and samples without clearing unrelated preferences or other users' evidence. In demo mode a non-personal boolean pause flag prevents automatic reseeding until explicit restore.
  - Offline device-local storage still cannot provide server-side identity, access control, audit logging, encrypted-at-rest storage, legal compliance, or protection against a malicious device owner.

### 🎨 User Interface
- ✅ **Material Design 3** with custom theming
- ✅ **Role-based Color Schemes**:
  - User/Reporter: Blue theme (#0ea5a4)
  - Admin/Healthcare Worker: Orange theme (#ff8a00)
- ✅ **Responsive Layouts**:
  - Mobile-optimized spacing
  - Large, accessible input fields
  - Clear visual hierarchy
- ✅ **Animations**:
  - Loading states with pulse animations
  - Smooth transitions
  - Button feedback

## 🛠️ Technology Stack

- **Framework**: Flutter 3.35.1+
- **Language**: Dart 3.9.0+
- **State Management**: StatefulWidget (with Provider-ready structure)
- **Local Storage**: SharedPreferences 2.2.2
- **Location Services**: Geolocator 13.0.4
- **Speech Recognition**: Speech-to-Text 7.3.0
- **Permissions**: Permission Handler 11.4.0
- **Platform**: Android & iOS (tested on Android)

## 📦 Dependencies

```yaml
dependencies:
  # Core
  flutter: sdk
  cupertino_icons: ^1.0.8
  
  # Storage
  hive: ^2.2.3
  hive_flutter: ^1.1.0
  shared_preferences: ^2.2.2
  
  # Speech
  speech_to_text: ^7.3.0
  
  # Utilities
  uuid: ^4.4.0
  path_provider: ^2.1.3
  share_plus: ^12.0.0
  provider: ^6.1.2
  
  # Device Features
  permission_handler: ^11.3.0
  geolocator: ^13.0.1
```

## 🚀 Getting Started

### Prerequisites

- Flutter SDK 3.7 or higher
- Android Studio / Xcode
- Android device or emulator (API level 21+)
- iOS device or simulator (iOS 12.0+)

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/srikrishnadeveloper/Water-Quality-Monitoring-App.git
   cd Water-Quality-Monitoring-App
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Run the app**
   ```bash
   # List available devices
   flutter devices
   
   # Run on specific device
   flutter run -d <device-id>
   
   # Or simply
   flutter run
   ```

### Building for Production

```bash
# Android APK
flutter build apk --release

# Android App Bundle
flutter build appbundle --release

# iOS
flutter build ios --release
```

## 📱 How to Use

### For Reporters (Users)

1. **Register**
   - Open the app
   - Toggle role to "User"
   - Fill in: Name, Email, Password, Age, Address, Phone
   - Click "Sign Up"

2. **Submit Water Quality Report**
   - Login with your credentials
   - Choose the water-source type and urgency
   - Enter location (or tap GPS to auto-fetch)
   - Confirm the pre-filled phone number
   - Enter field observations manually, or tap Voice for speech input
   - Tap "Store report offline"

3. **View Your Reports**
   - Scroll to "My offline report history"
   - See source, urgency, location, timestamp and the current review status

4. **Erase Your Local Data**
   - Use the trash action in the workspace app bar
   - Read the exact-scope confirmation, then erase only if you want your account and linked evidence removed from this device

### For Healthcare Workers (Admins)

1. **Register**
   - Toggle role to "Admin"
   - Fill in: Name, Email, Password
   - Accept Terms & Conditions
   - Click "Sign Up"

2. **Monitor and Review Reports**
   - Login to view the health-officer dashboard
   - Review reporter/report/needs-action/resolved counts
   - Filter the queue by new, investigating or resolved
   - Open each evidence card for source, urgency, phone, location and observations
   - Start investigation, mark resolved, or reopen reports; reporter history reflects the same status

## 📂 Project Structure

```
lib/
├── main.dart                    # App entry point
├── models/                      # Data models (ready for Hive)
│   └── user.dart
├── pages/                       # Screen widgets
│   ├── admin_page.dart         # Admin dashboard
│   ├── home_page.dart          # User dashboard with reports
│   ├── login_page.dart         # Authentication screen
│   └── registration_page.dart  # User/Admin registration
├── services/                    # Business logic
│   └── user_storage_service.dart  # Data persistence layer
└── widgets/                     # Reusable components (planned)

android/                         # Android-specific configuration
ios/                            # iOS-specific configuration
```

## 🔒 Permissions

The app requires the following permissions:

### Android
- `INTERNET` - For future online features
- `ACCESS_FINE_LOCATION` - GPS location for reports
- `ACCESS_COARSE_LOCATION` - Network-based location
- `RECORD_AUDIO` - Speech-to-text functionality

### iOS (in Info.plist)
- `NSLocationWhenInUseUsageDescription`
- `NSMicrophoneUsageDescription`

## ✅ Currently Implemented

### Core Features
- [x] User registration with role-specific fields
- [x] Admin registration with terms acceptance
- [x] Login with email/password validation
- [x] Role-based authentication
- [x] Secure logout
- [x] Session persistence

### User Features
- [x] Offline-first reporter dashboard
- [x] Structured water-quality report form
- [x] Water-source type and urgency metadata
- [x] Location input (manual + GPS auto-fetch)
- [x] Phone number field (pre-filled)
- [x] Multi-line text input for field observations
- [x] Speech-to-text for data entry
- [x] Local report history with live review status

### Admin Features
- [x] Health-officer dashboard with operational statistics
- [x] Reporter/report/needs-action/resolved counts
- [x] Shared device-local review queue
- [x] New/investigating/resolved filters
- [x] Start-investigation, mark-resolved and reopen actions
- [x] Evidence-rich report cards with contact and location metadata

### Technical Features
- [x] Offline-first data storage
- [x] GPS location services
- [x] Speech recognition integration
- [x] Permission handling
- [x] Role-based theming
- [x] Responsive UI design
- [x] Loading states and animations
- [x] Error handling and validation

## 🚧 Planned Features

### High Priority
- [ ] **Hive Database Migration**: Replace SharedPreferences with Hive for better performance and type safety
- [ ] **Text-to-Speech**: Read reports aloud for accessibility
- [ ] **Report Export**: Export reports to JSON/CSV format
- [ ] **Share Functionality**: Share reports via email/messaging
- [ ] **Data Backup/Restore**: Export and import all data

### Medium Priority
- [ ] **Sample Collection**: Enhanced water sample tracking
- [ ] **Report Categories**: Categorize water quality issues
- [ ] **Photo Attachments**: Add images to reports
- [ ] **Notifications**: Local notifications for admin alerts
- [ ] **Advanced Search**: Search reports by location, notes and date
- [ ] **Data Visualization**: Charts and graphs for trends

### Low Priority
- [ ] **Multi-language Support**: Internationalization (i18n)
- [ ] **Dark Mode**: Theme switching
- [ ] **Advanced Analytics**: Water quality trends
- [ ] **Map Integration**: View reports on map
- [ ] **Biometric Authentication**: Fingerprint/Face ID login
- [ ] **Cloud Sync**: Optional backend sync (with offline-first)

## 🧪 Testing

```bash
# Run unit tests
flutter test

# Run integration tests
flutter test integration_test

# Run with coverage
flutter test --coverage
```

## 🐛 Known Issues

1. **Speech recognition availability**: Web/browser speech support depends on the browser and microphone permission. Explicit `WATER_DEMO` builds include a demo transcript fallback so the workflow can be reviewed without hardware; production builds use the real speech plugin only.

2. **Location Permission**: On first launch, location permissions need to be manually granted for auto-fetch to work. Explicit demo builds fill a deterministic local coordinate for review.

3. **Device-local scope**: Reports and users are stored locally on the device/browser profile. There is no backend or cross-device sync yet; cloud sync remains a low-priority enhancement.

## 🤝 Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📄 License

This project is open source and available under the [MIT License](LICENSE).

## 👥 Team

- **Developer**: Sri Krishna
- **Role**: Full Stack Flutter Developer
- **Organization**: Water Quality Monitoring Initiative

## 📞 Support

For support, please contact:
- Email: srik2@example.com
- Issues: [GitHub Issues](https://github.com/srikrishnadeveloper/Water-Quality-Monitoring-App/issues)

## 🙏 Acknowledgments

- Flutter team for the amazing framework
- Open source community for the packages used
- Healthcare workers and community reporters for their feedback

## 📝 Changelog

### Version 1.0.0 (Current)
- ✅ Initial release
- ✅ Basic authentication system
- ✅ User and Admin dashboards
- ✅ Water quality report submission
- ✅ Speech-to-text integration
- ✅ GPS location services
- ✅ Message system
- ✅ Offline data storage

---

**Made with ❤️ using Flutter**

*Last Updated: January 20, 2026*

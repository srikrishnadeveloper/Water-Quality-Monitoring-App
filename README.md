# Water Quality Monitoring App 💧

A Flutter-based mobile application for reporting and monitoring water quality issues. Designed for both **Reporters (Users)** and **Healthcare Workers (Admins)** with full offline functionality.

## 📱 Overview

This app enables community reporters to submit water quality reports with location data and voice input, while healthcare workers can monitor submissions, manage users, and collect sample data. All data is stored locally on the device, ensuring the app works completely offline.

## Demo web build

For screenshots, design review, or a credential-free walkthrough, build the explicit demo mode:

```bash
flutter build web --dart-define=WATER_DEMO=true
```

The demo build seeds two local accounts — `demo@water.local` for the reporter role and `admin@water.local` for the healthcare-worker role. Both use the password `demo123`. Demo data remains local to the browser/device; leave `WATER_DEMO` unset for normal registration and authentication.

## ✨ Features

### 🔐 Authentication & User Management
- ✅ Role-based registration (User/Reporter and Admin/Healthcare Worker)
- ✅ Secure login with email and password
- ✅ Role-specific fields during registration:
  - **Users**: Age, Address, Phone Number
  - **Admins**: Terms & Conditions acceptance
- ✅ Current user session management
- ✅ Secure logout with navigation reset

### 👤 User/Reporter Features
- ✅ **Dashboard** with quick access to all features
- ✅ **Water Quality Reports**:
  - Location input (manual or GPS auto-fetch)
  - Phone number field (pre-filled from profile)
  - Multi-line data entry with **Speech-to-Text** 🎤
  - Real-time location services with permission handling
- ✅ **Message System**: Send messages/alerts to admin
- ✅ **View Profile**: See user information
- ✅ Role-based theming (Blue color scheme)

### 👨‍⚕️ Admin/Healthcare Worker Features
- ✅ **Admin Dashboard**:
  - Display total registered users count
  - Display total messages/reports count
  - Quick access to all admin functions
- ✅ **View All Reports**: See all submitted water quality reports
- ✅ **View All Messages**: Monitor user messages and alerts
- ✅ **User Management**: View list of all registered users
- ✅ **Data Management**: Clear all data functionality
- ✅ Role-based theming (Orange color scheme)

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
- **Speech Recognition**: Speech-to-Text 6.6.2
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
  
  # Speech & Audio
  flutter_tts: ^3.8.5
  speech_to_text: ^6.6.2
  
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
   git clone <repository-url>
   cd water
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
   - Enter location (or tap 📍 to auto-fetch GPS)
   - Enter phone number
   - Enter water quality data:
     - Type manually, OR
     - Tap 🎤 "Speech" button and speak
   - Tap "Submit"

3. **View Your Reports**
   - Access from the dashboard
   - See all your submitted reports

### For Healthcare Workers (Admins)

1. **Register**
   - Toggle role to "Admin"
   - Fill in: Name, Email, Password
   - Accept Terms & Conditions
   - Click "Sign Up"

2. **Monitor Reports**
   - Login to view the dashboard
   - See total users and messages count
   - Tap "View Reports" to see all submissions
   - Tap "View Messages" to see user alerts

3. **Manage Users**
   - Tap "View Users" to see all registered users
   - Review user information
   - Monitor system usage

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
- [x] User dashboard with navigation
- [x] Water quality report form
- [x] Location input (manual + GPS auto-fetch)
- [x] Phone number field (pre-filled)
- [x] Multi-line text input for data
- [x] Speech-to-text for data entry
- [x] Message submission to admin
- [x] View own reports

### Admin Features
- [x] Admin dashboard with statistics
- [x] User count display
- [x] Message count display
- [x] View all user reports
- [x] View all messages
- [x] View all users
- [x] Clear all data functionality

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
- [ ] **Offline Indicator**: Show connectivity status banner

### Medium Priority
- [ ] **Sample Collection**: Enhanced water sample tracking
- [ ] **Report Categories**: Categorize water quality issues
- [ ] **Photo Attachments**: Add images to reports
- [ ] **Report Status**: Track report processing status
- [ ] **Notifications**: Local notifications for admin alerts
- [ ] **Search & Filter**: Search reports by location/date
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

1. **Speech-to-Text Build Issue**: The app currently uses `speech_to_text: ^6.6.2` which has some Android build compatibility issues. May need to upgrade to `^7.3.0` when network allows.

2. **Location Permission**: On first launch, location permissions need to be manually granted for auto-fetch to work.

3. **Network Dependencies**: Some dependencies (`flutter_tts`, `connectivity_plus`, `path_provider`, `share_plus`) are temporarily disabled due to build issues. These will be re-enabled once network connectivity is stable.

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
- Issues: [GitHub Issues](https://github.com/yourusername/water/issues)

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

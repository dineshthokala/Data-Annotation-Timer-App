# Interval Timer App

A powerful, cross-platform interval timer application built with Flutter, featuring session logging, productivity analytics, and seamless cloud synchronization.

## Features

### 🕒 Advanced Timer Functionality
- **Interval Timer**: Create custom work/rest intervals with precise control
- **Pomodoro Support**: Built-in Pomodoro technique presets
- **Custom Presets**: Save and reuse your favorite timer configurations
- **Visual Progress**: Real-time progress indicators and animations
- **Background Operation**: Continue timing even when app is minimized

### 📊 Session Tracking & Analytics
- **Comprehensive Logging**: Automatically track all timer sessions
- **Productivity Dashboard**: Visualize your time usage patterns
- **Session Categories**: Organize sessions by project or activity type
- **Time Analytics**: Track daily and weekly goals
- **Earnings Calculator**: Calculate potential earnings based on hourly rate

### ☁️ Cloud Synchronization
- **Supabase Integration**: Secure cloud storage and sync
- **Offline-First**: Works without internet connection
- **Cross-Device Sync**: Access your data on any device
- **Data Backup**: Never lose your session history

### 🎨 User Experience
- **Beautiful UI**: Aurora background with glass morphism design
- **Dark Theme**: Easy on the eyes for extended use
- **Haptic Feedback**: Satisfying button interactions
- **Customizable Settings**: Tailor the app to your preferences
- **Notifications**: Get alerted when intervals complete

### 🔧 Technical Features
- **Multi-Platform**: Android, iOS, Web, Windows, Linux, macOS
- **Local Storage**: SQLite database for offline functionality
- **Push Notifications**: Local notifications for timer alerts
- **Screen Wake Lock**: Keep screen awake during sessions
- **Audio Feedback**: Custom sounds for interval completion
- **Currency Conversion**: Support for multiple currencies

## Screenshots

*[Add screenshots here when available]*

## Installation

### Prerequisites
- Flutter SDK (3.0.0 or higher)
- Dart SDK (3.0.0 or higher)
- Android Studio / Xcode (for mobile development)
- Supabase account (for cloud features)

### Setup Instructions

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/interval-timer-app.git
   cd interval-timer-app
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Supabase**
   - Create a new project at [supabase.com](https://supabase.com)
   - Copy your project URL and anon key
   - Update `lib/core/constants.dart` with your Supabase credentials:
     ```dart
     const String supabaseUrl = 'your-supabase-url';
     const String supabaseAnonKey = 'your-supabase-anon-key';
     ```

4. **Run the app**
   ```bash
   flutter run
   ```

### Platform-Specific Setup

#### Android
- Ensure Android SDK is installed
- Configure signing keys for release builds

#### iOS
- Open `ios/Runner.xcworkspace` in Xcode
- Configure signing certificates
- Enable push notifications in capabilities

#### Web
- Enable web support: `flutter config --enable-web`
- Build for web: `flutter build web`

#### Desktop
- Windows: `flutter config --enable-windows-desktop`
- Linux: `flutter config --enable-linux-desktop`
- macOS: `flutter config --enable-macos-desktop`

## Usage

### Getting Started
1. **Sign Up/Login**: Create an account or sign in with existing credentials
2. **Set Preferences**: Configure your hourly rate, goals, and settings
3. **Start Timing**: Choose a preset or create a custom timer
4. **Track Progress**: View your sessions in the logs and dashboard

### Timer Controls
- **Play/Pause**: Control timer execution
- **Reset**: Restart the current session
- **Skip Interval**: Jump to the next interval
- **Add Time**: Extend the current interval

### Managing Sessions
- **Categories**: Organize sessions by type (work, exercise, study, etc.)
- **Notes**: Add context to your sessions
- **Export**: Share session data via various formats

### Dashboard Insights
- **Time Distribution**: See how you spend your time
- **Goal Tracking**: Monitor progress toward daily/weekly goals
- **Productivity Trends**: Analyze your focus patterns
- **Earnings Summary**: Track potential income from timed activities

## Architecture

### Project Structure
```
lib/
├── app.dart                 # Main app widget with routing
├── main.dart               # App entry point with initialization
├── core/                   # Core utilities and services
│   ├── constants.dart      # App constants and configuration
│   ├── notification_service.dart
│   ├── theme/
│   └── utils.dart
├── data/                   # Data layer
│   ├── local/              # SQLite database
│   ├── models/             # Data models
│   ├── remote/             # Supabase integration
│   └── repositories/       # Data access abstraction
├── providers/              # State management (Provider pattern)
├── screens/                # UI screens
│   ├── auth/               # Authentication
│   ├── timer/              # Main timer interface
│   ├── logs/               # Session history
│   ├── dashboard/          # Analytics and insights
│   └── settings/           # User preferences
└── widgets/                # Reusable UI components
```

### State Management
The app uses the Provider pattern for state management:
- **TimerProvider**: Manages timer state and logic
- **SessionProvider**: Handles session data and CRUD operations
- **SettingsProvider**: Manages user preferences and settings

### Data Flow
1. **Local First**: All data is stored locally in SQLite
2. **Sync on Demand**: Data syncs to Supabase when online
3. **Conflict Resolution**: Server-side conflict resolution for synced data

## Dependencies

### Core Dependencies
- **flutter**: UI framework
- **provider**: State management
- **supabase_flutter**: Backend as a service
- **sqflite**: Local SQLite database
- **shared_preferences**: Local key-value storage

### Feature Dependencies
- **audioplayers**: Audio playback for timer sounds
- **flutter_local_notifications**: Local push notifications
- **wakelock_plus**: Screen wake lock functionality
- **connectivity_plus**: Network connectivity monitoring
- **share_plus**: Data sharing capabilities
- **http**: HTTP client for API calls

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Development Guidelines
- Follow Flutter best practices
- Write tests for new features
- Update documentation for API changes
- Ensure cross-platform compatibility

## Testing

Run tests with:
```bash
flutter test
```

Run integration tests:
```bash
flutter test integration_test/
```

## Building for Production

### Android APK
```bash
flutter build apk --release
```

### iOS IPA
```bash
flutter build ios --release
```

### Web
```bash
flutter build web --release
```

## Privacy & Security

- **Data Ownership**: Your data belongs to you
- **Encryption**: All data is encrypted in transit and at rest
- **Anonymous Usage**: No personal data collection for analytics
- **Open Source**: Transparent code for security audits

## Support

- **Issues**: Report bugs on GitHub Issues
- **Discussions**: Join community discussions
- **Documentation**: Check the wiki for detailed guides

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- Built with ❤️ using Flutter
- Powered by Supabase for backend services
- Icons and sounds from various open source projects

---

**Made with Flutter** | **Cross-Platform Timer App** | **Productivity Tool**

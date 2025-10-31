# Fit Flex Club - Copilot Instructions

Fit Flex Club is a Flutter fitness app with separate trainer and client interfaces, built using Clean Architecture, BLoC pattern, and Firebase backend.

## Architecture & Organization

### Core Structure
- **Clean Architecture**: Features follow `data/`, `domain/`, `presentation/` layers
- **BLoC Pattern**: State management via `flutter_bloc` with dedicated blocs/cubits per feature
- **Dependency Injection**: Uses `get_it` + `injectable` for service locator pattern
- **Feature-based**: Organized under `lib/src/features/` with 11 main features

### Key Features
```
lib/src/features/
├── authentication/     # Auth flow, Firebase Auth integration
├── broadcast/         # Announcements, reactions, trainer-client communication
├── chat/             # Real-time messaging between trainers/clients
├── client_management/ # Trainer managing client profiles & workout plans
├── client_profile/    # Client onboarding & profile creation
├── dashboard/        # Separate dashboards for trainers vs clients
├── syncmanager/      # Offline/online data synchronization
├── trainer_profile/  # Trainer profile management
├── workout_history/  # Client workout tracking & history
├── workout_management/ # Creating/editing workout plans & exercises
└── workout_tracking/  # Real-time workout session tracking
```

### Core Services
- `lib/src/core/common/services/service_locator.dart` - Dependency injection setup
- `lib/src/core/common/routes/go_router.dart` - Complex nested routing with StatefulShellRoute
- `lib/src/core/db/` - Local database using Drift ORM

## Development Patterns

### BLoC Implementation
- All features use BLoC pattern with `@injectable` annotation
- Cubits for simple state changes, Blocs for complex event handling
- Example: `AuthenticationBloc` handles auth events, state changes, and redirects

### Firebase Integration
- **Project**: `fitflexclub-fa604` 
- **Services**: Auth, Firestore, Storage, Messaging (push notifications)
- **Configuration**: Auto-generated via FlutterFire CLI in `firebase_options.dart`
- **Real-time**: Firestore streams for chat, announcements, workout sync

### Routing Architecture
- **go_router** with complex nested shell routing
- Separate navigation shells for trainer (`StatefulShellRoute.indexedStack`)
- Authentication-based redirects in router configuration
- Route protection based on user type (trainer vs client)

### Local Database
- **Drift** ORM for offline-first approach
- Tables for workouts, exercises, client data, sync status
- Background sync when connectivity restored

## Code Conventions

### State Management
```dart
// Standard BLoC pattern with injectable
@injectable
class AuthenticationBloc extends Bloc<AuthenticationEvent, AuthenticationState> {
  // Constructor injection of use cases
  AuthenticationBloc({required this.usecase}) : super(AuthenticationInitial());
}
```

### Service Registration
- Register services in `service_locator.dart` with `@injectable`
- Use `getIt.allReady()` to ensure all services ready before app launch
- Access via `getIt<ServiceType>()` throughout app

### Navigation
```dart
// Use context.go() for navigation with nested routes
context.go('/trainer-profile/client-details', extra: {'client': clientData});
```

### Asset Management
- Images: `assets/images/` (logos, backgrounds, app icons)
- Emojis: `assets/emojis/` (custom reaction emojis for social features)
- Configure in `pubspec.yaml` assets section

## Build Configuration

### Development Setup
```bash
# Standard Flutter setup
flutter pub get
flutter pub run build_runner build  # Generate injectable/drift code

# Firebase setup (already configured)
# firebase init  # Already done - see firebase.json

# Platform-specific builds
flutter build apk --release  # Android
flutter build ipa --release  # iOS
```

### Key Dependencies
- **State Management**: `flutter_bloc`, `equatable`
- **DI**: `get_it`, `injectable` (requires `build_runner`)
- **Database**: `drift`, `drift_flutter` 
- **Firebase**: `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`
- **UI/Navigation**: `go_router`, `flutter_slidable`, `table_calendar`
- **Media**: `image_picker`, `video_player`, `just_audio`, `record`

### App Configuration
- **Target**: Portrait-only orientation (locked in `main.dart`)
- **Splash**: Custom splash screen via `flutter_native_splash`
- **Icons**: Custom launcher icons via `flutter_launcher_icons`
- **Platforms**: Android, iOS, Web (Firebase configured for all)

## Firebase Functions
- Node.js functions in `/functions` directory
- Handles push notifications and server-side operations
- Deploy with `firebase deploy --only functions`

## Common Workflows

### Adding New Features
1. Create feature under `lib/src/features/new_feature/`
2. Follow Clean Architecture: `data/`, `domain/`, `presentation/`
3. Register services/blocs in service locator with `@injectable`
4. Add routes to `go_router.dart` if needed
5. Run `flutter pub run build_runner build`

### Testing
- Unit tests in `/test` directory
- Widget testing for UI components
- Integration tests for Firebase functionality

## Offline/Online Sync
- `SyncManagerBloc` handles data synchronization
- Connectivity monitoring in `app.dart`
- Local-first with Drift database, sync to Firestore when online
- Toast notifications for sync status
# GoRouter Implementation

This app has been updated to use GoRouter for navigation instead of the traditional Navigator.push approach.

## Files Created

1. **`app_router.dart`** - Contains the main GoRouter configuration with all routes
2. **`routes.dart`** - Contains route constants for easy access throughout the app

## How to Use

### Basic Navigation

Instead of using `Navigator.push()`, use `context.go()`:

```dart
// Old way
Navigator.push(
  context,
  MaterialPageRoute(builder: (context) => const SomeScreen()),
);

// New way with GoRouter
context.go(Routes.someScreen);
```

### Bottom Navigation with ShellRoute

The bottom navigation is implemented using GoRouter's `ShellRoute` feature:

- **ShellRoute**: Wraps the bottom navigation bar around child routes
- **Tab Switching**: Uses `context.go()` to navigate between tabs
- **State Preservation**: Each tab maintains its own navigation state
- **Back Navigation**: Proper back button handling with tab switching

```dart
// Navigate to a specific tab
context.go(Routes.home);     // Home tab
context.go(Routes.suppliers); // Suppliers tab
context.go(Routes.wallet);   // Wallet tab
context.go(Routes.cart);     // Cart tab
context.go(Routes.myPurchases); // My purchases tab
context.go(Routes.profile);  // Profile tab
```

### Available Routes

#### Initial Routes
- `Routes.splash` - Splash screen
- `Routes.welcome` - Welcome screen

#### Auth Routes
- `Routes.createAccount` - Create account screen
- `Routes.login` - Login screen
- `Routes.newUserRegistration` - New user registration
- `Routes.checkMobileNumber` - Check mobile number
- `Routes.location` - Location screen

#### Main App Routes (Bottom Navigation Tabs)
- `Routes.home` - Home screen
- `Routes.suppliers` - Suppliers screen
- `Routes.wallet` - Wallet screen
- `Routes.cart` - Cart screen
- `Routes.myPurchases` - My purchases screen
- `Routes.profile` - Profile screen

#### Feature Routes
- `Routes.category` - Category screen
- `Routes.itemsOfCategory` - Items of category screen
- `Routes.payment` - Payment screen
- `Routes.summary` - Summary screen
- `Routes.branches` - Branches screen
- `Routes.nowBranch` - Now branch screen
- `Routes.productionDistribution` - Production distribution screen
- `Routes.offers` - Offers screen

#### Profile Drawer Routes
- `Routes.myRequests` - My requests screen
- `Routes.salvationists` - Salvationists screen
- `Routes.myProfile` - My profile screen
- `Routes.orderBalance` - Order balance screen
- `Routes.callScreen` - Call screen
- `Routes.facilityType` - Facility type screen
- `Routes.imageEstablishment` - Image establishment screen

#### Contact Routes
- `Routes.contactUs` - Contact us screen

## Benefits of GoRouter

1. **Type Safety** - Route names are constants, reducing typos
2. **Centralized Routing** - All routes are defined in one place
3. **Better Performance** - More efficient navigation handling
4. **Deep Linking Support** - Easy to implement deep linking
5. **Web Support** - Better web navigation support
6. **Testing** - Easier to test navigation flows
7. **ShellRoute** - Better bottom navigation with state preservation

## Migration Notes

- All `Navigator.push()` calls have been replaced with `context.go()`
- All `Navigator.pushReplacement()` calls have been replaced with `context.go()`
- All `Navigator.pushAndRemoveUntil()` calls have been replaced with `context.go()`
- The app now uses `MaterialApp.router` instead of `MaterialApp`
- Bottom navigation uses `ShellRoute` for better state management
- Tab switching preserves navigation state within each tab

## Adding New Routes

To add a new route:

1. Add the route constant to `Routes` class in `routes.dart`
2. Add the route configuration to `AppRouter.router` in `app_router.dart`
3. Use `context.go(Routes.newRoute)` for navigation

### Adding Routes to Bottom Navigation

To add a new tab to the bottom navigation:

1. Add the route constant to `Routes` class
2. Add the route to the `ShellRoute` in `AppRouter.router`
3. Update the `MyBottomNavBarScreen` with the new tab details

## Example Usage

```dart
import 'package:go_router/go_router.dart';
import 'package:bayaa_delivery/core/routes/routes.dart';

// Navigate to a screen
onPressed: () {
  context.go(Routes.home);
}

// Navigate to a specific tab
onPressed: () {
  context.go(Routes.suppliers);
}

// Navigate to a feature screen
onPressed: () {
  context.go(Routes.category);
}
```

## Bottom Navigation Behavior

- **Tab Switching**: Tapping a tab navigates to that tab's route
- **Same Tab Tap**: Tapping the same tab resets to the tab's root
- **Back Button**: 
  - If not on first tab, goes to previous tab
  - If on first tab, shows double-tap to exit dialog
- **State Preservation**: Each tab maintains its own navigation stack

# Feature Synchronization Implementation Guide

## Overview
Implemented real-time feature synchronization between the Estate Admin App and Resident App. When an admin enables/disables features in the estate app, residents in their app will see those changes reflected instantly.

## What Was Implemented

### 1. **Features Model** (`lib/src/common/model/features.dart`)
Created a comprehensive Features model that tracks which features are available:
- `invitations` - Guest invitation system
- `complaints` - Complaint filing system  
- `meetings` - Community meetings
- `announcements` - Estate announcements
- `polls` - Community voting/polls
- `ads` - Estate advertisements

**Key Methods:**
- `Features.basePlan()` - Creates a plan with all features disabled by default
- `fromMap()` / `toMap()` - Firestore serialization
- `copyWith()` - Immutable updates
- `==` and `hashCode()` - Equality comparison

### 2. **Updated EstateUser Model** 
Added `Features? features` field to `EstateUser` class:
- Residents now carry their estate's current feature set
- Features are serialized/deserialized with user data
- Automatically defaults to `Features.basePlan()` if not provided

### 3. **Updated Estate Model**
Added `Features features` field to `Estate` class:
- Admin-level feature management
- Email field made nullable for flexibility
- Full feature serialization support

### 4. **Features Repository** (`lib/src/modules/estate/repository/features_repository.dart`)
Created a repository to manage feature data:

```dart
// Watch estate features in real-time
Stream<Features> watchEstateFeatures(String estateId)

// One-time fetch
Future<Features> getEstateFeatures(String estateId)
```

**How it works:**
- Listens to the `estate` collection in Firestore
- Extracts the `features` field
- Returns empty Features if not found
- Provides a reactive stream for UI updates

### 5. **Enhanced UserProvider** (`lib/src/modules/estate/provider/user_provider.dart`)
Added feature watching capability:

```dart
// Watches estate features and auto-updates user features
void watchEstateFeatures(String estateId)
```

**Flow:**
1. User loads → `getUser()` fetches user data
2. After user load → `watchEstateFeatures()` starts listening
3. Estate features change → Stream updates
4. User's features automatically sync with estate

### 6. **Updated DashboardCard Widget**
Enhanced the DashboardCard component:
- Added `isEnabled` parameter to disable unavailable features
- Shows "Not Available" overlay when feature is disabled
- Colors fade when disabled
- Clicking disabled features shows: *"[Feature] is not available for your estate"*

**Usage:**
```dart
DashboardCard(
  asset: AppAssets.invitations,
  color: AppColors.purpleLight,
  title: 'Invitations',
  subTitle: 'View invitation history',
  isEnabled: userState.user.value?.features?.invitations ?? false,
  onPressed: () => context.push(AppRoutes.invitations),
)
```

### 7. **Dashboard Integration**
Updated `dashboard_loaded_screen.dart` to pass feature status:
- **Invitations** → `features.invitations`
- **Meetings** → `features.meetings`
- **Complaints** → `features.complaints`
- **Polls** → `features.polls`

### 8. **Utility Function** (`lib/src/utils/utils.dart`)
Added feedback for disabled features:
```dart
void showFeatureNotAvailable(BuildContext context, String featureName)
```

## Real-Time Flow

### When Admin Enables/Disables a Feature:

```
Admin App (Estate)
    ↓
Firestore Updates estate.features
    ↓
FeaturesRepository.watchEstateFeatures() detects change
    ↓
Stream emits new Features object
    ↓
UserProvider updates user.features
    ↓
UI Rebuilds with new feature state
    ↓
Resident sees feature enabled/disabled instantly
```

## Data Structure in Firestore

```json
{
  "estate": {
    "estate_id": {
      "name": "Green Valley Estate",
      "features": {
        "invitations": true,
        "complaints": true,
        "meetings": false,
        "announcements": true,
        "polls": false,
        "ads": false
      }
    }
  },
  "users": {
    "user_id": {
      "uid": "user_123",
      "estate_id": "estate_1",
      "features": {
        "invitations": true,
        "complaints": true,
        "meetings": false,
        "announcements": true,
        "polls": false,
        "ads": false
      }
    }
  }
}
```

## Key Benefits

✅ **Real-Time Sync** - Features update instantly without app reload  
✅ **User-Friendly** - Clear visual feedback for unavailable features  
✅ **Scalable** - Supports unlimited feature flags  
✅ **Type-Safe** - Dart/Riverpod provides compile-time safety  
✅ **Efficient** - Only listens to data that's needed  
✅ **Backward Compatible** - Defaults gracefully if features not set

## Testing Checklist

1. **Firestore Setup**
   - Ensure `estate` collection has `features` field
   - Ensure `users` collection has `features` field

2. **Feature Toggling**
   - Admin disables Invitations feature
   - Resident app immediately shows disabled state
   - Clicking shows "not available" message

3. **Re-enable**
   - Admin enables feature again
   - Resident sees it re-enable in real-time

4. **Offline Behavior**
   - Features default to last known state
   - Network reconnects and syncs

## Future Enhancements

- Add feature tier plans (Basic, Premium, Enterprise)
- Feature usage analytics/quotas
- Batch feature updates
- Feature request/trial system
- Per-user feature overrides
- Feature expiration dates

## Troubleshooting

**Features not syncing?**
1. Check Firestore rules allow read access to `estate` collection
2. Verify `features` field exists in Firestore documents
3. Check that `watchEstateFeatures()` is called in `getUser()`

**Features showing as disabled when enabled?**
1. Verify Firestore data has correct boolean values
2. Check user's `features` field in Firestore
3. Clear app cache and reload

**Performance issues?**
1. Consider adding debounce to stream updates
2. Limit listeners with proper disposal
3. Use `showSummaryOnly` to filter widget tree

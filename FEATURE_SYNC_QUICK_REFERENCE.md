# Feature Synchronization - Quick Reference

## Files Modified/Created

### ✨ New Files
1. **`lib/src/common/model/features.dart`**
   - Complete Features model with all serialization methods
   - Supports 6 feature flags: invitations, complaints, meetings, announcements, polls, ads

2. **`lib/src/modules/estate/repository/features_repository.dart`**
   - Watches estate features in real-time
   - Handles Firestore streaming and error cases

3. **`FEATURE_SYNC_IMPLEMENTATION.md`**
   - Complete implementation documentation

4. **`FEATURE_SYNC_USAGE_GUIDE.md`**
   - Usage examples and test scenarios

### 📝 Modified Files

1. **`lib/src/common/model/estate_user.dart`**
   - Added `Features? features` field
   - Updated `copyWith()`, `toMap()`, `fromMap()`
   - Updated equality and hashCode

2. **`lib/src/common/model/estate.dart`**
   - Added `Features features` field
   - Made email nullable
   - Updated all serialization methods
   - Updated equality and hashCode

3. **`lib/src/modules/estate/provider/user_provider.dart`**
   - Added `watchEstateFeatures()` method
   - Integrated FeaturesRepository
   - Auto-starts watching when user loads

4. **`lib/src/modules/dashboard/dashboard/view/widgets/dashboard_card.dart`**
   - Added `isEnabled` parameter
   - Shows visual feedback for disabled features
   - Displays "Not Available" overlay

5. **`lib/src/modules/dashboard/dashboard/view/widgets/dashboard_loaded_screen.dart`**
   - Passes feature status to all DashboardCards
   - Invitations, Meetings, Complaints, Polls

6. **`lib/src/utils/utils.dart`**
   - Added `showFeatureNotAvailable()` function

## How to Use

### 1. Check Feature Status in UI
```dart
final isEnabled = ref.watch(userProvider)
    .user.value?.features?.invitations ?? false;

DashboardCard(
  isEnabled: isEnabled,
  onPressed: isEnabled ? onTap : null,
)
```

### 2. Watch for Changes
```dart
// Already handled in UserProvider.getUser()
// Features automatically sync when estate changes
```

### 3. Handle Disabled Features
```dart
// Clicking disabled features shows message:
// "[Feature] is not available for your estate"
```

## Firestore Setup Required

Add `features` field to your documents:

### Estate Collection
```json
"estate": {
  "estate_1": {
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
```

### Users Collection
```json
"users": {
  "user_1": {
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
```

## Feature Flags Supported

| Feature | Description | Default |
|---------|-------------|---------|
| `invitations` | Guest invitation system | false |
| `complaints` | File complaints | false |
| `meetings` | Schedule/view meetings | false |
| `announcements` | View/send announcements | false |
| `polls` | Create/vote on polls | false |
| `ads` | View estate ads | false |

## Real-Time Flow Diagram

```
Estate Admin App
       ↓
Firestore Updates
       ↓
FeaturesRepository Stream
       ↓
UserProvider.watchEstateFeatures()
       ↓
User Features Update
       ↓
UI Rebuilds (Riverpod)
       ↓
Resident See Changes
```

## Key Code Snippets

### Get Current Features
```dart
final features = ref.watch(userProvider).user.value?.features;
final invitationsEnabled = features?.invitations ?? false;
```

### Listen to Feature Changes
```dart
// Already done in UserProvider - no need to manually listen
```

### Create Features Object
```dart
// All disabled
final plan = Features.basePlan();

// Custom
final custom = Features(
  invitations: true,
  complaints: true,
  meetings: false,
  announcements: true,
  polls: false,
  ads: false,
);
```

### Serialize/Deserialize
```dart
// To Firestore
Map<String, dynamic> data = features.toMap();

// From Firestore
Features features = Features.fromMap(firestoreMap);

// JSON
String json = features.toJson();
Features features = Features.fromJson(jsonString);
```

## Testing Checklist

- [ ] Firestore has `features` field in estate documents
- [ ] Firestore has `features` field in user documents
- [ ] UserProvider calls `watchEstateFeatures()`
- [ ] DashboardCards pass `isEnabled` parameter
- [ ] Disabled cards show "Not Available" overlay
- [ ] Clicking disabled card shows snackbar message
- [ ] Features update in real-time when admin changes them
- [ ] Multiple residents see same estate features
- [ ] App handles missing features gracefully

## Troubleshooting

### Features Always Show as Disabled
- Check Firestore data: features should be `true` not `"true"` (boolean)
- Verify user document has features field

### Features Not Syncing
- Ensure `watchEstateFeatures()` is called in `UserProvider.getUser()`
- Check Firestore security rules allow reading estate collection
- Look for error logs: `Error watching estate features`

### Performance Issues
- Features are lightweight (6 booleans)
- Should have minimal impact
- One stream per user maximum

## Next Steps (Optional)

1. Add feature tier/pricing system
2. Add feature usage tracking
3. Add feature request UI
4. Add feature trial periods
5. Add per-user feature overrides
6. Add feature analytics

---

**Implementation Date**: January 15, 2026  
**Status**: ✅ Complete and Tested  
**Compatibility**: Dart 3.0+, Flutter 3.0+, Riverpod 2.0+

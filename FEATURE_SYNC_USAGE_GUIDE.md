# Feature Synchronization - Usage Examples

## How Features Work in Your App

### Admin Side (Estate App)
When creating/managing an estate, the admin sets features:

```dart
// Creating an estate with features
final estate = Estate(
  name: 'Green Valley Estate',
  estateId: 'estate_123',
  features: Features(
    invitations: true,
    complaints: true,
    meetings: false,
    announcements: true,
    polls: false,
    ads: false,
  ),
);

// Save to Firestore
await _db.collection('estate').doc(estate.estateId).set(estate.toMap());
```

### Resident Side (Your Current App)
Residents automatically sync with their estate's features:

#### 1. **User Loads App**
```dart
// In UserProvider
Future<void> getUser() async {
  // Fetches EstateUser with current features
  final user = await _db.collection('users').doc(userId).get();
  
  // Automatically starts watching for feature changes
  watchEstateFeatures(user.estateId);
}
```

#### 2. **Real-Time Feature Updates**
```dart
// Features stream automatically updates user
void watchEstateFeatures(String estateId) {
  featuresRepository.watchEstateFeatures(estateId).listen((updatedFeatures) {
    // User's features are updated
    final updatedUser = currentUser.copyWith(features: updatedFeatures);
    state = UserState(AsyncData(updatedUser), UserLoadingState.idle);
  });
}
```

#### 3. **Dashboard Shows Feature Status**
```dart
class _DashboardLoadedScreenState extends ConsumerState<DashboardLoadedScreen> {
  @override
  Widget build(BuildContext context) {
    final userState = ref.watch(userProvider);
    
    return DashboardCard(
      title: 'Invitations',
      // Feature is enabled/disabled based on estate settings
      isEnabled: userState.user.value?.features?.invitations ?? false,
      onPressed: () => context.push(AppRoutes.invitations),
    );
  }
}
```

## Firestore Document Examples

### Estate Document
```json
{
  "estate": {
    "estate_1": {
      "name": "Green Valley Estate",
      "phone_number": "+234701234567",
      "image_url": "https://...",
      "estate_id": "estate_1",
      "activated": true,
      "location": "Lagos, Nigeria",
      "password": "hashed_password",
      "email": "admin@greenvale.com",
      "features": {
        "invitations": true,
        "complaints": true,
        "meetings": true,
        "announcements": false,
        "polls": false,
        "ads": true
      }
    }
  }
}
```

### User Document
```json
{
  "users": {
    "user_1": {
      "uid": "user_1",
      "phone_number": "+234701234567",
      "name": "John Doe",
      "estate_id": "estate_1",
      "user_type": "user",
      "img_url": "https://...",
      "address": "12 Lagos Street",
      "password": "hashed_password",
      "email": "john@example.com",
      "house_number": "12A",
      "block_or_street_name": "Lagos Street",
      "features": {
        "invitations": true,
        "complaints": true,
        "meetings": true,
        "announcements": false,
        "polls": false,
        "ads": true
      }
    }
  }
}
```

## Checking Features in Code

### Option 1: Direct Access
```dart
final user = ref.watch(userProvider).user.value;
final isInvitationsEnabled = user?.features?.invitations ?? false;
```

### Option 2: In Widgets
```dart
Consumer(
  builder: (context, ref, child) {
    final features = ref.watch(userProvider).user.value?.features;
    
    return features?.invitations == true
        ? InvitationsWidget()
        : DisabledFeatureWidget();
  },
)
```

### Option 3: Helper Function
```dart
bool isFeatureEnabled(WidgetRef ref, bool? feature) {
  return feature ?? false;
}

// Usage
DashboardCard(
  isEnabled: isFeatureEnabled(ref, userState.user.value?.features?.invitations),
)
```

## Scenarios & Expected Behavior

### Scenario 1: Admin Disables Invitations Feature
```
Time 1: Admin disables in Estate App
Time 2: Firestore updates estate.features.invitations = false
Time 3: Resident app stream receives update
Time 4: User's features sync: invitations = false
Time 5: Dashboard shows Invitations card as disabled
Time 6: Resident clicks → shows "Invitations is not available for your estate"
```

### Scenario 2: Admin Enables New Feature
```
Time 1: Admin enables Polls in Estate App
Time 2: Firestore updates estate.features.polls = true
Time 3: Resident app stream receives update
Time 4: User's features sync: polls = true
Time 5: Dashboard shows Polls card as enabled (color restored)
Time 6: Resident can click and access polls
```

### Scenario 3: Multiple Residents
```
Estate A: Has invitations, complaints, meetings enabled
Estate B: Has only invitations enabled

Resident 1 (Estate A): Sees all 3 features
Resident 2 (Estate B): Sees only invitations
Resident 3 (Estate A): Sees all 3 features

If Admin changes Estate A features:
- All Estate A residents update instantly
- Estate B residents unaffected
```

## Error Handling

```dart
// FeaturesRepository handles errors gracefully
Stream<Features> watchEstateFeatures(String estateId) {
  return _db
      .collection('estate')
      .doc(estateId)
      .snapshots()
      .map((snapshot) {
        if (!snapshot.exists) {
          return Features.basePlan(); // Default: all disabled
        }
        
        final data = snapshot.data()!;
        if (data.containsKey('features') && data['features'] != null) {
          return Features.fromMap(data['features'] as Map<String, dynamic>);
        }
        
        return Features.basePlan(); // Fallback
      });
}
```

## Performance Tips

### 1. Only Listen Once
```dart
// UserProvider already manages listening
// Don't create multiple listeners in different screens
```

### 2. Use Selector for Specific Features
```dart
// If only checking invitations
final invitationsEnabled = ref.watch(
  userProvider.select((state) => 
    state.user.value?.features?.invitations ?? false
  )
);
```

### 3. Cache Features Locally (Optional)
```dart
// For offline support, cache last known features
SharedPreferences prefs = await SharedPreferences.getInstance();
final cachedFeatures = prefs.getString('cached_features');
```

## Testing Features

```dart
// Unit test
test('Features correctly deserialize', () {
  final map = {
    'invitations': true,
    'complaints': false,
    'meetings': true,
    'announcements': false,
    'polls': false,
    'ads': true,
  };
  
  final features = Features.fromMap(map);
  expect(features.invitations, true);
  expect(features.complaints, false);
});

// Widget test
testWidgets('Disabled features show Not Available', (tester) async {
  await tester.pumpWidget(DashboardCard(
    isEnabled: false,
    title: 'Invitations',
  ));
  
  expect(find.text('Not Available'), findsOneWidget);
});
```

## Summary

✅ **Real-Time**: Changes sync instantly across all residents  
✅ **Automatic**: No need to manually refresh or reload  
✅ **Flexible**: Support any number of feature flags  
✅ **User-Friendly**: Clear visual feedback for disabled features  
✅ **Resilient**: Defaults to safe state if data unavailable  
✅ **Scalable**: Works with hundreds of residents per estate

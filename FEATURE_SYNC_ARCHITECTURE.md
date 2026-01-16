# Feature Synchronization Architecture

## System Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                     ESTATE ADMIN APP                            │
│                   (Manages Features)                            │
│                                                                 │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  Admin Dashboard                                         │  │
│  │  - Toggle Features ON/OFF                              │  │
│  │  - invitations, complaints, meetings, etc.             │  │
│  └──────────────────────────────────────────────────────────┘  │
│                          ↓                                      │
│                   Saves to Firestore                           │
└─────────────────────────────────────────────────────────────────┘
                            ↓
        ┌───────────────────────────────────────┐
        │   FIRESTORE (Real-time Database)      │
        │                                       │
        │  collection: estate                   │
        │  ├─ estate_1                         │
        │  │  ├─ name: "Green Valley"          │
        │  │  ├─ features: {                   │
        │  │  │    invitations: true           │
        │  │  │    complaints: true            │
        │  │  │    meetings: false             │
        │  │  │    ...                         │
        │  │  └─ }                             │
        │  └─ estate_2                         │
        │     └─ ...                           │
        └───────────────────────────────────────┘
                      ↑ (Stream)
        ┌─────────────────────────────────────┐
        │  RESIDENT APP (This App)            │
        │  (Consumes Features)                │
        └─────────────────────────────────────┘
                      ↑
        ┌─────────────────────────────────────┐
        │  FeaturesRepository                 │
        │                                     │
        │  watchEstateFeatures(estateId)      │
        │  → Stream<Features>                 │
        │                                     │
        │  getEstateFeatures(estateId)        │
        │  → Future<Features>                 │
        └─────────────────────────────────────┘
                      ↑
        ┌─────────────────────────────────────┐
        │  UserProvider                       │
        │                                     │
        │  getUser()                          │
        │  └─ watchEstateFeatures()           │
        │     └─ Updates user.features        │
        └─────────────────────────────────────┘
                      ↑
        ┌─────────────────────────────────────┐
        │  UI Layer (Riverpod)                │
        │                                     │
        │  ref.watch(userProvider)            │
        │  ├─ user.features.invitations       │
        │  ├─ user.features.meetings          │
        │  └─ user.features.complaints        │
        └─────────────────────────────────────┘
                      ↑
        ┌─────────────────────────────────────┐
        │  Dashboard Components               │
        │                                     │
        │  DashboardCard(                     │
        │    isEnabled: features.invitations  │
        │  )                                  │
        └─────────────────────────────────────┘
                      ↑
        ┌─────────────────────────────────────┐
        │  User sees enabled/disabled state   │
        │  - Enabled: Can click and use       │
        │  - Disabled: Shows "Not Available"  │
        └─────────────────────────────────────┘
```

## Data Flow Sequence

### Initial Load
```
User Opens App
    ↓
UserProvider.getUser() runs
    ↓
Fetch user from Firestore
    ↓
Set AsyncData(user)
    ↓
watchEstateFeatures(user.estateId) starts
    ↓
Listen to estate.features stream
    ↓
UI renders with current features
```

### Feature Changed by Admin
```
Admin disables "Meetings"
    ↓
Estate doc updated in Firestore
    ↓
FeaturesRepository stream emits new Features
    ↓
UserProvider receives update
    ↓
updateUservalue(user.copyWith(features: newFeatures))
    ↓
Riverpod notifies all watchers
    ↓
DashboardCard rebuilds with isEnabled: false
    ↓
UI shows Meetings as disabled
```

## Model Relationships

```
┌──────────────┐
│   Features   │ (6 booleans)
├──────────────┤
│ invitations  │
│ complaints   │
│ meetings     │
│ announcements│
│ polls        │
│ ads          │
└──────────────┘
       ↑ has
       │
    ┌──┴──────────────┬──────────────┐
    │                 │              │
┌───────────────────────────────────────────────┐
│          EstateUser (Resident)                 │
├───────────────────────────────────────────────┤
│ uid: String                                   │
│ name: String                                  │
│ estateId: String                             │
│ features: Features (from their estate)        │
└───────────────────────────────────────────────┘
                     ↑ belongs to
                     │
┌───────────────────────────────────────────────┐
│            Estate (Admin Managed)             │
├───────────────────────────────────────────────┤
│ estateId: String                             │
│ name: String                                  │
│ phoneNumber: String                           │
│ features: Features (set by admin)             │
└───────────────────────────────────────────────┘
```

## State Management with Riverpod

```
userProvider (StateNotifierProvider<UserProvider, UserState>)
│
├─ input: UserProvider (extends StateNotifier)
│  │
│  ├─ getUser() → Fetches from Firestore
│  ├─ watchEstateFeatures() → Listens to stream
│  └─ updateUservalue() → Updates state
│
└─ output: UserState
   │
   ├─ user: AsyncValue<EstateUser>
   │  │
   │  ├─ AsyncLoading → Loading spinner
   │  ├─ AsyncData(EstateUser) → User with features
   │  └─ AsyncError → Error state
   │
   └─ loadingState: UserLoadingState
      ├─ idle
      └─ loading
```

## Feature Availability Check

```
┌─────────────────────────────────┐
│  Resident clicks on Feature     │
└─────────────────────────────────┘
           ↓
┌─────────────────────────────────┐
│ Check: user.features.feature... │
└─────────────────────────────────┘
           ↓
   ┌───────┴────────┐
   ↓                ↓
[true]           [false]
   │                │
   ↓                ↓
Navigate        Show Overlay
to Feature      "Not Available"
                │
                ↓
           Show SnackBar
         "[Feature] is not
          available for
          your estate"
```

## Firestore Collection Structure

```
firestore
│
├─ estate (Admin manages)
│  │
│  └─ {estateId}
│     ├─ name: String
│     ├─ phoneNumber: String
│     ├─ imageUrl: String
│     ├─ location: String
│     ├─ password: String
│     ├─ email: String (optional)
│     ├─ activated: Boolean
│     │
│     └─ features: {          ← Updated by admin
│        ├─ invitations: Boolean
│        ├─ complaints: Boolean
│        ├─ meetings: Boolean
│        ├─ announcements: Boolean
│        ├─ polls: Boolean
│        └─ ads: Boolean
│
├─ users (Residents)
│  │
│  └─ {userId}
│     ├─ uid: String
│     ├─ name: String
│     ├─ estateId: String
│     ├─ phoneNumber: String
│     ├─ address: String
│     ├─ userType: String ("user", "security", "manager")
│     ├─ email: String (optional)
│     │
│     └─ features: {          ← Syncs with estate.features
│        ├─ invitations: Boolean
│        ├─ complaints: Boolean
│        ├─ meetings: Boolean
│        ├─ announcements: Boolean
│        ├─ polls: Boolean
│        └─ ads: Boolean
│
└─ ...other collections...
```

## Error Handling Flow

```
FeaturesRepository.watchEstateFeatures()
│
├─ Document exists?
│  ├─ Yes → Continue
│  └─ No → Return Features.basePlan()
│
├─ Has features field?
│  ├─ Yes → Parse it
│  └─ No → Return Features.basePlan()
│
└─ Stream error?
   ├─ Print error
   └─ Continue with last known value
```

## Performance Optimization

```
┌──────────────────────────────────┐
│  Single Stream per User          │
├──────────────────────────────────┤
│ ✓ Only 1 Firestore listener      │
│ ✓ Automatically disposed          │
│ ✓ Updates cascade via Riverpod    │
│ ✓ No duplicate listeners          │
└──────────────────────────────────┘

┌──────────────────────────────────┐
│  Efficient Serialization          │
├──────────────────────────────────┤
│ ✓ Small payload (6 booleans)     │
│ ✓ Fast deserialization            │
│ ✓ Minimal memory footprint        │
│ ✓ Indexed for quick lookups       │
└──────────────────────────────────┘
```

## Deployment Checklist

- [ ] Firestore security rules updated (allow reading estate collection)
- [ ] Estate documents have `features` field
- [ ] User documents have `features` field
- [ ] Features model deployed
- [ ] FeaturesRepository deployed
- [ ] UserProvider updated with watching
- [ ] DashboardCard updated with isEnabled
- [ ] Dashboard screen passes feature flags
- [ ] Utils has showFeatureNotAvailable()
- [ ] Test on real device
- [ ] Monitor Firestore usage
- [ ] Verify real-time updates work

---

## Technology Stack

- **Database**: Firebase Firestore (Real-time)
- **State Management**: Riverpod (Reactive)
- **Language**: Dart 3.0+
- **Framework**: Flutter 3.0+
- **Pattern**: MVVM + Repository

## Scalability

- **Features**: Up to 100+ flags (easily expandable)
- **Residents**: Works with thousands per estate
- **Estates**: No practical limit
- **Concurrency**: Real-time for all connected users
- **Data Size**: Features = ~200 bytes per user

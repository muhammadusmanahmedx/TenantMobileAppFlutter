# Firebase Firestore Setup Instructions

Your app is connecting to Firebase correctly but Firestore queries are timing out. 
This means Firestore security rules are blocking access or Firestore isn't enabled.

## Steps to Fix:

### 1. Enable Firestore Database
1. Go to [Firebase Console](https://console.firebase.google.com)
2. Select your project: **tenentappflutter**
3. In the left sidebar, click **Firestore Database**
4. If you see "Create database", click it and choose:
   - **Start in test mode** (for development)
   - Select a location (closest to you)
   - Click **Enable**

### 2. Update Firestore Security Rules
1. In Firestore Database, click the **Rules** tab
2. Replace the existing rules with this (for development/testing):

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Allow read/write access to all documents (DEVELOPMENT ONLY)
    match /{document=**} {
      allow read, write: if true;
    }
  }
}
```

3. Click **Publish**

**IMPORTANT**: These rules allow anyone to read/write. For production, you should add proper authentication:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Hostels collection - anyone can read
    match /hostels/{hostelId} {
      allow read: if true;
      allow write: if request.auth != null;
    }
    
    // Users collection - only authenticated users can read/write their own data
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Tickets collection - only authenticated users
    match /tickets/{ticketId} {
      allow read, write: if request.auth != null;
    }
  }
}
```

### 3. Add Hostel Data
1. In Firestore Database, click **+ Start collection**
2. Collection ID: `hostels`
3. Click **Next**
4. Add documents with these fields:
   - Document ID: Auto-ID
   - Field: `name` (type: string)
   - Value: `Bread and Bed`
5. Click **Save**
6. Repeat to add more hostels:
   - Punjab Boys Hostel
   - Sunrise Hostel
   - Green Valley Hostel

### 4. Restart Your App
After completing the above steps:
1. Stop the Flutter app (press `q` in terminal)
2. Run `flutter run` again
3. The hostels should now load successfully

## Verification
When the app starts, you should see in the console:
```
=== FIRESTORE DEBUG ===
Firebase App Name: [DEFAULT]
Firebase Project ID: tenentappflutter
Attempting to fetch from hostels collection...
SUCCESS: Fetched X documents from hostels collection
```

If you still see timeouts, check:
- Firestore is enabled (not "Realtime Database")
- Security rules are published
- Your internet connection is working
- No firewall blocking googleapis.com

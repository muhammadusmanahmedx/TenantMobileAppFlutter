// Demo Dues Data for Firestore
// Copy these documents to your Firestore 'dues' collection

/*
Collection: dues

Document 1:
{
  "userId": "YOUR_USER_UID_HERE",
  "personalId": "TEN-20250127-00001",
  "amount": 4000,
  "dueDate": "2025-01-31T00:00:00.000Z",
  "fine": 0,
  "discount": 0,
  "isPaid": false,
  "paidDate": null,
  "description": "Mess Fee - January 2025"
}

Document 2:
{
  "userId": "YOUR_USER_UID_HERE",
  "personalId": "TEN-20250127-00001",
  "amount": 3000,
  "dueDate": "2025-01-31T00:00:00.000Z",
  "fine": 0,
  "discount": 0,
  "isPaid": false,
  "paidDate": null,
  "description": "Hostel Fee - January 2025"
}

Document 3:
{
  "userId": "YOUR_USER_UID_HERE",
  "personalId": "TEN-20250127-00001",
  "amount": 7000,
  "dueDate": "2025-02-15T00:00:00.000Z",
  "fine": 500,
  "discount": 0,
  "isPaid": false,
  "paidDate": null,
  "description": "Laundry Fee - Overdue"
}

Document 4:
{
  "userId": "YOUR_USER_UID_HERE",
  "personalId": "TEN-20250127-00001",
  "amount": 5000,
  "dueDate": "2025-01-31T00:00:00.000Z",
  "fine": 0,
  "discount": 1000,
  "isPaid": false,
  "paidDate": null,
  "description": "Service Charge - Early Payment Discount"
}

Document 5 (Paid example):
{
  "userId": "YOUR_USER_UID_HERE",
  "personalId": "TEN-20250127-00001",
  "amount": 2500,
  "dueDate": "2024-12-31T00:00:00.000Z",
  "fine": 0,
  "discount": 0,
  "isPaid": true,
  "paidDate": "2024-12-25T00:00:00.000Z",
  "description": "Internet Fee - December 2024"
}

Instructions:
1. Go to Firebase Console > Firestore Database
2. Create/Open the 'dues' collection
3. Add each document above
4. Replace "YOUR_USER_UID_HERE" with the actual user's UID from Firebase Authentication
5. Replace "TEN-20250127-00001" with the user's actual personalId from the users collection
6. Auto-generate document IDs or use custom ones
*/

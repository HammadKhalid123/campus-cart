# Quick Integration Guide - Sell Feature

## Step 1: Update Main Router/Navigation

In your main navigation file (likely `routes` or `main.dart`), add the SellScreen:

```dart
import 'screens/sell_screen.dart';

// In your route definitions:
'/sell': (context) => const SellScreen(),
```

## Step 2: Update Bottom Navigation Bar

Ensure your `CampusBottomNavBar` routes to SellScreen when Sell tab (index 2) is selected.

In `widgets/campus_bottom_nav_bar.dart`, update the navigation:

```dart
void _navigateToIndex(int index) {
  switch(index) {
    case 0: // Home
      Navigator.of(context).pushReplacementNamed('/home');
      break;
    case 1: // Buy
      Navigator.of(context).pushReplacementNamed('/buy');
      break;
    case 2: // Sell
      Navigator.of(context).pushReplacementNamed('/sell');
      break;
    case 3: // Likes/Profile
      Navigator.of(context).pushReplacementNamed('/profile');
      break;
  }
}
```

## Step 3: Fix User ID Reference

In `lib/screens/sell_screen.dart`, find and replace:

```dart
// OLD (lines ~130 and ~280):
sellerId: 'current_user_id',
'userId': 'current_user_id',

// NEW:
import 'package:firebase_auth/firebase_auth.dart';

// Then replace with:
sellerId: FirebaseAuth.instance.currentUser?.uid ?? 'anonymous',
'userId': FirebaseAuth.instance.currentUser?.uid ?? 'anonymous',
```

Full context:

```dart
// Around line 130
final product = ProductModel(
  id: '',
  sellerId: FirebaseAuth.instance.currentUser?.uid ?? 'anonymous',
  title: _itemNameController.text.trim(),
  description: _descriptionController.text.trim(),
  category: _selectedCategory!,
  listingType: ListingType.sell,
  price: double.tryParse(_sellingPriceController.text) ?? 0,
  condition: _selectedCondition,
  imageUrls: imageUrls,
  createdAt: DateTime.now(),
  isAvailable: true,
  sellerInfo: {
    'userId': FirebaseAuth.instance.currentUser?.uid ?? 'anonymous',
  },
);
```

## Step 4: Check Firebase Permissions

### Android (android/app/src/main/AndroidManifest.xml)

Add these permissions:

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" />
```

### iOS (ios/Runner/Info.plist)

Add these keys in the `<dict>` section:

```xml
<key>NSCameraUsageDescription</key>
<string>Campus Cart needs access to your camera to upload product photos</string>

<key>NSPhotoLibraryUsageDescription</key>
<string>Campus Cart needs access to your photos to upload product images</string>

<key>NSPhotoLibraryAddOnlyUsageDescription</key>
<string>Campus Cart needs to save photos</string>
```

## Step 5: Install Dependencies

Run in your project root:

```bash
flutter pub get
```

This will install the `image_picker` package specified in pubspec.yaml.

## Step 6: Test the Feature

1. Run your app: `flutter run`
2. Navigate to the Sell tab (index 2 in bottom nav)
3. Try uploading an image
4. Fill in product details
5. Click "List Item"
6. Check Firestore Console to verify product was saved
7. Check Firebase Storage to verify images were uploaded

## Example Test Data

Use this to quickly test:

```
Item Name: Test Bookcase
Category: Furniture
Original Price: 5000
Selling Price: 3500
Condition: Good
Usage Period: 2 months
Description: Wooden bookcase in excellent condition. 5 shelves, original packaging. Perfect for dorm room storage. No damage or scratches.
```

## Troubleshooting

### Images not uploading
- Check Firebase Storage rules allow write access
- Check internet connection
- Check image file sizes are under 10MB

### Product not saving
- Verify user is authenticated
- Check Firestore rules allow write to 'products' collection
- Check user ID is valid

### App crashes on image picker
- Ensure image_picker is installed: `flutter pub get`
- Rebuild app: `flutter clean && flutter pub get && flutter run`

### Category dropdown not working
- Ensure AppConstants is imported correctly
- Check build context is available

## File Structure

```
lib/
├── screens/
│   ├── buy_screen.dart
│   ├── sell_screen.dart ← NEW
│   └── ...
├── services/
│   ├── firestore_service.dart
│   ├── storage_service.dart ← NEW
│   └── ...
├── utils/
│   ├── app_colors.dart
│   ├── app_constants.dart ← NEW
│   ├── image_picker_util.dart ← NEW
│   └── responsive.dart
├── models/
│   └── product_model.dart
└── widgets/
    └── campus_bottom_nav_bar.dart
```

## What Happens When User Lists Item

1. User fills form and clicks "List Item"
2. Form validation occurs
3. Images are uploaded to Firebase Storage (`products/` folder)
4. Product document created in Firestore with:
   - Product details (name, category, price, condition, description)
   - Image URLs from Storage
   - Seller ID
   - Timestamp
   - Available status = true
5. Success dialog shown
6. Form resets for next listing

## Database Records Created

### Firestore (products collection)
```
{
  "id": "auto-generated",
  "sellerId": "user-uid",
  "title": "Item name",
  "description": "Full description",
  "category": "Category name",
  "listingType": "sell",
  "price": 3500,
  "condition": "Good",
  "imageUrls": ["url1", "url2", "url3"],
  "createdAt": timestamp,
  "updatedAt": null,
  "isAvailable": true,
  "sellerInfo": {
    "userId": "user-uid"
  }
}
```

### Firebase Storage
```
products/
  product_TIMESTAMP_1.jpg
  product_TIMESTAMP_2.jpg
  product_TIMESTAMP_3.jpg
```

## Need Help?

Check the complete documentation in `SELL_FEATURE_DOCUMENTATION.md`

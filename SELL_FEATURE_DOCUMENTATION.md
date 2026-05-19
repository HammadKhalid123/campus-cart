# Campus Cart - Sell Screen Implementation Documentation

## Overview
Complete implementation of the Sell Item screen with full frontend, backend, and database integration for the Campus Cart Flutter application.

## Files Created/Modified

### 1. **lib/screens/sell_screen.dart** (NEW)
Complete selling form screen with all requested features:

#### Features Implemented:
- **Item Name Field**: Text input for product name
- **Image Management**:
  - Multiple image picker (up to 3 images)
  - Camera capture option
  - Gallery picker option
  - Image preview with delete functionality
  - Visual indicator showing number of images selected

- **Category Selection**:
  - Dropdown with predefined categories (Books, Electronics, Furniture, Clothing, Sports, Accessories, Kitchen, Beauty, Gadgets, Other)
  - "Add Custom Category" option
  - Custom category dialog

- **Price Fields**:
  - Original Price field
  - Selling Price field
  - Number input validation

- **Condition Selection**:
  - Radio buttons for conditions: New, Like New, Good, Fair
  - Using AppConstants for consistency

- **Usage Period Field**:
  - Text field for specifying how long the item has been used
  - Examples: "2 months", "1 year"

- **Description**:
  - Text area (4 lines) for manual description
  - AI Description button (placeholder for future AI integration)
  - Will scan product images and auto-generate descriptions

- **Form Validation**:
  - All fields are validated before submission
  - Clear error messages to users

- **Image Upload**:
  - Multiple image upload to Firebase Storage
  - Concurrent upload handling
  - Loading indicators

- **Database Integration**:
  - Saves product to Firestore
  - Stores seller information
  - Sets product as available
  - Auto-generates product ID

### 2. **lib/services/storage_service.dart** (NEW)
Firebase Storage service for handling image uploads:

#### Methods:
- `uploadImage()`: Upload single image
- `uploadMultipleImages()`: Batch upload multiple images
- `deleteImage()`: Delete single image
- `deleteMultipleImages()`: Batch delete images
- `getDownloadUrl()`: Get download URL from storage path

#### Features:
- Error handling and exception throwing
- Path-based organization (products, profiles, reviews folders)
- Download URL generation for uploaded images

### 3. **lib/utils/app_constants.dart** (NEW)
Centralized constants for the entire application:

#### Includes:
- Product categories list
- Product conditions list
- Usage duration options
- Image constraints (max 3 images, max 10MB)
- Form validation rules (min/max lengths)
- Price constraints
- Firebase collection names
- Storage paths

#### Benefits:
- Single source of truth for all constants
- Easy to update across the app
- Type-safe constant references

### 4. **lib/utils/image_picker_util.dart** (NEW)
Utility class for image handling operations:

#### Methods:
- `pickImageFromGallery()`: Pick single image
- `pickMultipleImagesFromGallery()`: Pick multiple images
- `captureImageFromCamera()`: Capture from camera
- `getFileSizeInMB()`: Get file size
- `isValidImage()`: Validate image file

#### Features:
- Image quality compression (85%)
- File size validation
- Format validation (.jpg, .jpeg, .png, .gif, .webp)
- Reusable across the app

### 5. **pubspec.yaml** (MODIFIED)
Added new dependency:
- `image_picker: ^1.0.0` - For camera and gallery image selection

### 6. **lib/models/product_model.dart** 
Already had all necessary fields for sell products:
- title, description, category
- price (for selling price)
- condition
- imageUrls
- sellerId, sellerInfo
- createdAt, updatedAt
- isAvailable

## Data Flow

```
User Input (Sell Screen)
    ↓
Form Validation
    ↓
Image Upload (Storage Service → Firebase Storage)
    ↓
Product Model Creation
    ↓
Firestore Add (Firestore Service → Firebase Database)
    ↓
Success/Error Response
```

## Database Schema (Firestore)

### Products Collection
```
products/
  {productId}/
    id: string
    sellerId: string
    title: string
    description: string
    category: string
    listingType: "sell"
    price: number (selling price)
    condition: string
    imageUrls: array[string]
    createdAt: timestamp
    isAvailable: boolean
    sellerInfo: object
      userId: string
```

## Storage Structure (Firebase Storage)

```
gs://bucket/
  products/
    product_TIMESTAMP_1.jpg
    product_TIMESTAMP_2.jpg
    product_TIMESTAMP_3.jpg
```

## Integration Steps

### 1. Update Navigation
Add sell screen route in your main navigation/router:

```dart
// In your router configuration
SellScreen: (context) => const SellScreen(),
```

### 2. Update Bottom Navigation
Ensure bottom nav bar routing includes SellScreen at index 2 (Sell tab).

### 3. Firebase Configuration
Your Firebase project should already have:
- Firestore Database enabled
- Storage bucket enabled
- Authentication configured

### 4. Permissions (Android & iOS)
Already needed for image_picker, ensure you have:
- Camera permissions in AndroidManifest.xml
- Photo library permissions in Info.plist

### 5. Replace User ID
In `sell_screen.dart`, replace `'current_user_id'` with actual authenticated user ID:

```dart
// Get from AuthService or FirebaseAuth
final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
```

## Features Not Yet Implemented (Placeholders)

### AI Description
- Currently shows a dialog with "Coming Soon" message
- Future integration:
  1. Use ML Kit or Vision API to scan images
  2. Generate product description from image analysis
  3. Populate description field automatically
  4. Option to edit AI-generated text

## Validation Rules

### Item Name
- Min: 3 characters
- Max: 100 characters
- Required

### Category
- Must select from predefined or add custom
- Required

### Selling Price
- Must be a valid number
- Min: 0
- Max: 999,999
- Required

### Description
- Min: 10 characters
- Max: 500 characters
- Required

### Images
- Min: 1 image
- Max: 3 images
- Supported formats: JPG, JPEG, PNG, GIF, WebP
- Max size: 10MB per image

## Error Handling

- User-friendly error messages
- Snackbar notifications for errors
- Validation before submission
- Try-catch blocks for network operations
- Loading indicators during upload

## Future Enhancements

1. **AI Description Generation**: Implement Vision API integration
2. **Image Compression**: Compress images before upload
3. **Duplicate Detection**: Prevent duplicate listings
4. **Draft Saving**: Save draft listings
5. **Product Templates**: Quick fill common items
6. **Batch Upload**: Multiple products at once
7. **Live Preview**: Show how product will appear in marketplace
8. **Analytics**: Track successful listings

## Testing Checklist

- [ ] Pick single image from gallery
- [ ] Pick multiple images (up to 3)
- [ ] Capture image from camera
- [ ] Remove images
- [ ] Select predefined category
- [ ] Add custom category
- [ ] Enter valid product details
- [ ] Submit form with all fields
- [ ] Verify product appears in Firestore
- [ ] Verify images uploaded to Storage
- [ ] Test error messages for missing fields
- [ ] Test price validation
- [ ] Test description length validation

## Notes

- All services use proper exception handling
- Code follows Flutter best practices
- Uses AppConstants for maintainability
- Fully responsive design
- Follows app's color scheme and design system
- Ready for production with minor configuration changes

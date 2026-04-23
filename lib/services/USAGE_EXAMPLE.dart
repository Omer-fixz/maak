/// مثال على استخدام Firebase Service و Supabase Service
/// 
/// Example Firebase Usage:
/// ```dart
/// final firebaseService = FirebaseService();
/// 
/// // Sign Up
/// final userCredential = await firebaseService.signUp(
///   email: 'user@example.com',
///   password: 'password123',
/// );
/// 
/// // Sign In
/// final user = await firebaseService.signIn(
///   email: 'user@example.com',
///   password: 'password123',
/// );
/// 
/// // Fetch Data from Firestore
/// final data = await firebaseService.fetchData('users');
/// 
/// // Insert Data
/// await firebaseService.insertData('users', {
///   'name': 'Ahmed',
///   'email': 'ahmed@example.com',
/// });
/// 
/// // Update Data
/// await firebaseService.updateData('users', 'docId', {
///   'name': 'Ahmed Updated',
/// });
/// 
/// // Delete Data
/// await firebaseService.deleteData('users', 'docId');
/// 
/// // Listen to Collection Changes
/// firebaseService.listenToCollection('users').listen((snapshot) {
///   print('Data changed: ${snapshot.docs}');
/// });
/// 
/// // Upload File
/// final url = await firebaseService.uploadFile(
///   bucket: 'images',
///   path: 'profile/photo.jpg',
///   file: File('path/to/local/file.jpg'),
/// );
/// 
/// // Sign Out
/// await firebaseService.signOut();
/// ```
///
/// Example Supabase Usage:
/// ```dart
/// final supabaseService = SupabaseService();
/// 
/// // Initialize (usually done in main.dart)
/// await supabaseService.initialize();
/// 
/// // Sign Up
/// final response = await supabaseService.signUp(
///   email: 'user@example.com',
///   password: 'password123',
/// );
/// 
/// // Sign In
/// final user = await supabaseService.signIn(
///   email: 'user@example.com',
///   password: 'password123',
/// );
/// 
/// // Fetch Data
/// final data = await supabaseService.fetchData('users');
/// 
/// // Insert Data
/// final newData = await supabaseService.insertData('users', {
///   'name': 'Ahmed',
///   'email': 'ahmed@example.com',
/// });
/// 
/// // Update Data
/// await supabaseService.updateData('users', {
///   'name': 'Ahmed Updated',
/// }, 'recordId');
/// 
/// // Delete Data
/// await supabaseService.deleteData('users', 'recordId');
/// 
/// // Upload File
/// final url = await supabaseService.uploadFile(
///   bucket: 'avatars',
///   path: 'profile/photo.jpg',
///   file: File('path/to/local/file.jpg'),
/// );
/// 
/// // Get Current User
/// final user = supabaseService.client.auth.currentUser;
/// 
/// // Sign Out
/// await supabaseService.signOut();
/// ```

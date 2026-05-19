import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:maak/core/orders/public_order_id.dart';
import 'firebase_options.dart' as firebase_options;

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();

  factory FirebaseService() {
    return _instance;
  }

  FirebaseService._internal();

  late FirebaseAuth _auth;
  late FirebaseFirestore _firestore;
  late FirebaseStorage _storage;

  FirebaseAuth get auth => _auth;
  FirebaseFirestore get firestore => _firestore;
  FirebaseStorage get storage => _storage;

  Future<void> initialize() async {
    await Firebase.initializeApp(
      options: firebase_options.DefaultFirebaseOptions.currentPlatform,
    );
    _auth = FirebaseAuth.instance;
    _firestore = FirebaseFirestore.instance;
    _storage = FirebaseStorage.instance;
  }

  // Auth Methods
  Future<UserCredential> signUp({
    required String email,
    required String password,
  }) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  User? getCurrentUser() {
    return _auth.currentUser;
  }

  // Firestore Methods
  Future<List<Map<String, dynamic>>> fetchData(String collection) async {
    final snapshot = await _firestore.collection(collection).get();
    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  Future<String> insertData(
    String collection,
    Map<String, dynamic> data,
  ) async {
    final docRef = await _firestore.collection(collection).add(data);
    return docRef.id;
  }

  /// Firestore `orders` docs keyed by ULID (see `firebase/firestore.rules`).
  Future<String> createOrderWithPublicId({
    required String customerId,
    required Map<String, dynamic> fields,
  }) async {
    final publicId = PublicOrderId.generate();
    await _firestore.collection('orders').doc(publicId).set({
      ...fields,
      'customerId': customerId,
      'publicId': publicId,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
    return publicId;
  }

  Future<void> updateData(
    String collection,
    String docId,
    Map<String, dynamic> data,
  ) async {
    await _firestore.collection(collection).doc(docId).update(data);
  }

  Future<void> deleteData(String collection, String docId) async {
    await _firestore.collection(collection).doc(docId).delete();
  }

  Stream<QuerySnapshot> listenToCollection(String collection) {
    return _firestore.collection(collection).snapshots();
  }

  // Storage Methods
  Future<String> uploadFile({
    required String bucket,
    required String path,
    required dynamic file,
  }) async {
    final ref = _storage.ref(bucket).child(path);
    await ref.putFile(file);
    return await ref.getDownloadURL();
  }

  Future<void> deleteFile({
    required String bucket,
    required String path,
  }) async {
    await _storage.ref(bucket).child(path).delete();
  }
}

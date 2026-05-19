import 'package:ulid/ulid.dart';

/// Public, non-sequential order identifiers (ULID) to reduce enumeration attacks.
class PublicOrderId {
  PublicOrderId._();

  static String generate() => Ulid().toString();

  static bool looksLikePublicId(String id) {
    final t = id.trim();
    return t.length >= 26 && t.length <= 36;
  }
}

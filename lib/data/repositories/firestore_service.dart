import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../app_config.dart';
import '../../models/finding.dart';
import '../../models/history_event.dart';
import '../../models/investigation.dart';

class FirestoreService {
  bool get _enabled =>
      AppConfig.firebaseConfigured && !AppConfig.useDemoData && Firebase.apps.isNotEmpty;

  Future<List<Investigation>> loadInvestigations(String ownerId) async {
    if (!_enabled) return <Investigation>[];
    final QuerySnapshot<Map<String, dynamic>> snapshot = await _firestore
        .collection('investigations')
        .where('ownerId', isEqualTo: ownerId)
        .get();
    final List<Investigation> items = snapshot.docs
        .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
            Investigation.fromMap(doc.data(), id: doc.id))
        .toList();
    items.sort((Investigation a, Investigation b) =>
        b.updatedAt.compareTo(a.updatedAt));
    return items;
  }

  Future<void> saveInvestigation(Investigation investigation) async {
    if (!_enabled) return;
    await _firestore
        .collection('investigations')
        .doc(investigation.id)
        .set(investigation.toMap());
  }

  Future<void> deleteInvestigation(String id) async {
    if (!_enabled) return;
    final DocumentReference<Map<String, dynamic>> ref =
        _firestore.collection('investigations').doc(id);
    final QuerySnapshot<Map<String, dynamic>> findings =
        await ref.collection('findings').get();
    final QuerySnapshot<Map<String, dynamic>> history =
        await ref.collection('history').get();
    final WriteBatch batch = _firestore.batch();
    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in findings.docs) {
      batch.delete(doc.reference);
    }
    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in history.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(ref);
    await batch.commit();
  }

  Future<List<Finding>> loadFindings(String investigationId) async {
    if (!_enabled) return <Finding>[];
    final QuerySnapshot<Map<String, dynamic>> snapshot = await _firestore
        .collection('investigations')
        .doc(investigationId)
        .collection('findings')
        .get();
    return snapshot.docs
        .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
            Finding.fromMap(doc.data(), id: doc.id))
        .toList();
  }

  Future<void> saveFinding(Finding finding) async {
    if (!_enabled) return;
    await _firestore
        .collection('investigations')
        .doc(finding.investigationId)
        .collection('findings')
        .doc(finding.id)
        .set(finding.toMap());
  }

  Future<List<HistoryEvent>> loadHistory(String investigationId) async {
    if (!_enabled) return <HistoryEvent>[];
    final QuerySnapshot<Map<String, dynamic>> snapshot = await _firestore
        .collection('investigations')
        .doc(investigationId)
        .collection('history')
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs
        .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
            HistoryEvent.fromMap(doc.data(), id: doc.id))
        .toList();
  }

  Future<void> saveHistory(
    String investigationId,
    HistoryEvent event,
  ) async {
    if (!_enabled) return;
    await _firestore
        .collection('investigations')
        .doc(investigationId)
        .collection('history')
        .doc(event.id)
        .set(event.toMap());
  }

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
}
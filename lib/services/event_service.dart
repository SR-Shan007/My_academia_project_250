import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/event_model.dart';

class EventService {
  EventService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _events =>
      _firestore.collection(AppCollections.events);

  /// Live stream of events for the given courseIds.
  /// Chunks queries into groups of 30 to respect Firestore's `whereIn` limit.
  Stream<List<EventModel>> watchEventsForCourses(List<String> courseIds) {
    final uniqueIds = courseIds.toSet().toList();
    if (uniqueIds.isEmpty) {
      return Stream.value(const <EventModel>[]);
    }

    if (uniqueIds.length <= 30) {
      return _events.where('courseId', whereIn: uniqueIds).snapshots().map(
        (snapshot) {
          final events = snapshot.docs
              .map((doc) => EventModel.fromMap(doc.id, doc.data()))
              .toList();
          events.sort((a, b) => a.dateTime.compareTo(b.dateTime));
          return events;
        },
      );
    }

    // Combine multiple chunks of up to 30 courseIds without extra packages.
    final chunks = <List<String>>[];
    for (var i = 0; i < uniqueIds.length; i += 30) {
      final end = (i + 30 < uniqueIds.length) ? i + 30 : uniqueIds.length;
      chunks.add(uniqueIds.sublist(i, end));
    }

    final controller = StreamController<List<EventModel>>();
    final latestByChunk = <int, List<EventModel>>{};
    final subscriptions = <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];

    for (var i = 0; i < chunks.length; i++) {
      final sub = _events
          .where('courseId', whereIn: chunks[i])
          .snapshots()
          .listen(
            (snapshot) {
              latestByChunk[i] = snapshot.docs
                  .map((doc) => EventModel.fromMap(doc.id, doc.data()))
                  .toList();
              final merged = latestByChunk.values.expand((e) => e).toList()
                ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
              if (!controller.isClosed) controller.add(merged);
            },
            onError: (Object error, StackTrace stackTrace) {
              if (!controller.isClosed) controller.addError(error, stackTrace);
            },
          );
      subscriptions.add(sub);
    }

    controller.onCancel = () async {
      for (final sub in subscriptions) {
        await sub.cancel();
      }
      await controller.close();
    };

    return controller.stream;
  }

  Future<void> createEvent(EventModel event) async {
    await _events.add(event.toMap());
  }

  Future<void> updateEvent(EventModel event) async {
    await _events.doc(event.id).update(event.toMap());
  }

  Future<void> deleteEvent(String eventId) async {
    await _events.doc(eventId).delete();
  }
}

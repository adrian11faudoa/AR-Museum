import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';

class VisitState {
  final String? visitId;
  final String? museumId;
  final List<String> bookmarks;
  final List<String> interactedExhibits;
  const VisitState({this.visitId, this.museumId, this.bookmarks = const [], this.interactedExhibits = const []});
  VisitState copyWith({String? visitId, String? museumId, List<String>? bookmarks, List<String>? interactedExhibits}) =>
    VisitState(
      visitId:             visitId             ?? this.visitId,
      museumId:            museumId            ?? this.museumId,
      bookmarks:           bookmarks           ?? this.bookmarks,
      interactedExhibits:  interactedExhibits  ?? this.interactedExhibits,
    );
}

class VisitNotifier extends Notifier<VisitState> {
  @override
  VisitState build() => const VisitState();

  Future<void> startVisit(String museumId) async {
    try {
      final result = await ApiClient.instance.startVisit(museumId, {
        'deviceOs': 'flutter', 'appVersion': '1.0.0',
      });
      final data = result['data'] as Map<String, dynamic>;
      state = state.copyWith(visitId: data['id'] as String?, museumId: museumId);
    } catch (_) {
      state = state.copyWith(museumId: museumId);
    }
  }

  Future<void> endVisit() async {
    if (state.visitId == null || state.museumId == null) return;
    await ApiClient.instance.endVisit(state.visitId!, state.museumId!);
    state = const VisitState();
  }

  Future<void> logInteraction({required String exhibitId, required String type}) async {
    if (state.museumId == null) return;
    await ApiClient.instance.logInteraction(state.museumId!, {
      'visitId':         state.visitId,
      'exhibitId':       exhibitId,
      'interactionType': type,
      'sessionId':       state.visitId ?? 'anonymous',
    });
    state = state.copyWith(
      interactedExhibits: [...state.interactedExhibits, exhibitId],
    );
  }

  Future<void> bookmark(String exhibitId) async {
    state = state.copyWith(bookmarks: [...state.bookmarks, exhibitId]);
  }

  Future<void> removeBookmark(String exhibitId) async {
    state = state.copyWith(bookmarks: state.bookmarks.where((id) => id != exhibitId).toList());
  }
}

final visitProvider = NotifierProvider<VisitNotifier, VisitState>(VisitNotifier.new);

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../shared/models/exhibit.dart';

// Active museum ID — set on museum entry
final activeMuseumProvider = StateProvider<String?>((ref) => null);

// Paginated exhibit list
final allExhibitsProvider = FutureProvider.autoDispose<List<Exhibit>>((ref) async {
  final museumId = ref.watch(activeMuseumProvider);
  if (museumId == null) return [];
  final result = await ApiClient.instance.getExhibits(museumId: museumId);
  final items  = (result['data']?['items'] as List?) ?? [];
  return items.map((e) => Exhibit.fromJson(e as Map<String, dynamic>)).toList();
});

// Featured exhibits only
final featuredExhibitsProvider = FutureProvider.autoDispose<List<Exhibit>>((ref) async {
  final all = await ref.watch(allExhibitsProvider.future);
  return all.where((e) => e.isFeatured).take(10).toList();
});

// Single exhibit by ID
final exhibitByIdProvider = FutureProvider.autoDispose.family<Exhibit?, String>((ref, id) async {
  final museumId = ref.watch(activeMuseumProvider);
  if (museumId == null) return null;
  try {
    final result = await ApiClient.instance.getExhibit(id, museumId);
    return Exhibit.fromJson(result['data'] as Map<String, dynamic>);
  } catch (_) { return null; }
});

// Dummy gamification providers — replace with real impl
final activeTourProvider       = Provider<dynamic>((ref) => null);
final dailyChallengeProvider   = Provider<dynamic>((ref) => null);

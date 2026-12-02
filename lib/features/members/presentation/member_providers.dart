import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../data/member_repository.dart';
import '../domain/member_models.dart';

final memberRepositoryProvider = FutureProvider<MemberRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return MemberRepository(db);
});

final memberCategoriesProvider =
    FutureProvider<List<MemberCategory>>((ref) async {
  final repo = await ref.watch(memberRepositoryProvider.future);
  return repo.listCategories();
});

class MemberSearchFilter {
  const MemberSearchFilter({
    this.query = '',
    this.categoryId,
    this.status,
  });

  final String query;
  final String? categoryId;
  final String? status;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MemberSearchFilter &&
          query == other.query &&
          categoryId == other.categoryId &&
          status == other.status;

  @override
  int get hashCode => Object.hash(query, categoryId, status);
}

final memberSearchResultsProvider =
    FutureProvider.family<List<MemberListItem>, MemberSearchFilter>(
  (ref, filter) async {
    final repo = await ref.watch(memberRepositoryProvider.future);
    return repo.searchMembers(
      query: filter.query,
      categoryId: filter.categoryId,
      status: filter.status,
    );
  },
);

final memberDetailProvider =
    FutureProvider.family<MemberDetail?, String>((ref, memberId) async {
  final repo = await ref.watch(memberRepositoryProvider.future);
  return repo.getMemberDetail(memberId);
});

import '../../domain/entities/pasture.dart';
import '../../domain/repositories/pasture_repository.dart';
import '../datasources/pasture_local_data_source.dart';

class PastureRepositoryImpl implements PastureRepository {
  final PastureLocalDataSource local;
  PastureRepositoryImpl(this.local);

  @override
  Future<List<Pasture>> fetchAll() => local.loadAll();

  @override
  Future<Pasture?> getById(int id) async {
    final list = await local.loadAll();
    try {
      return list.firstWhere((e) => e.id == id);
    } catch (_) {
      return null;
    }
  }
}
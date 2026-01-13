import '../entities/pasture.dart';
import '../repositories/pasture_repository.dart';

class GetAllPastures {
  final PastureRepository repository;
  GetAllPastures(this.repository);
  Future<List<Pasture>> call() => repository.fetchAll();
}
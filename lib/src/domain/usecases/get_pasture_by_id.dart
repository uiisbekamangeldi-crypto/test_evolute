import '../entities/pasture.dart';
import '../repositories/pasture_repository.dart';

class GetPastureById {
  final PastureRepository repository;
  GetPastureById(this.repository);
  Future<Pasture?> call(int id) => repository.getById(id);
}
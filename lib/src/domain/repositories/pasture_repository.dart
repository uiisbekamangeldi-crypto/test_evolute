import '../entities/pasture.dart';

abstract class PastureRepository {
  Future<List<Pasture>> fetchAll();
  Future<Pasture?> getById(int id);
}
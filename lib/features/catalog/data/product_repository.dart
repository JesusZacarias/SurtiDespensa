import 'package:surtidespensa/features/catalog/models/product.dart';

abstract interface class ProductRepository {
  Future<List<Product>> search(String query, {ProductType? type});
  Future<Product> saveCustom(Product product);
}

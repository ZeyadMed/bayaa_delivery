part of "hive_service_impl.dart";

abstract interface class IPaginatedCache<T> {
  Future<void> clearCachedPage(String cacheKey);

  Future<void> cachePage(List<T> items, {String? cacheKey});

  Future<List<T>> getCachedPage({String? cacheKey});
}

class CategoriesPaginatedCache<CategoryModel>
    extends IPaginatedCache<CategoryModel> {
  final HiveServiceImpl _hiveServiceImpl;

  CategoriesPaginatedCache(this._hiveServiceImpl);

  @override
  Future<void> cachePage(List<CategoryModel> items, {String? cacheKey}) =>
      _hiveServiceImpl._cachePage(items, cacheKey: "categories$cacheKey");

  @override
  Future<List<CategoryModel>> getCachedPage({String? cacheKey}) =>
      _hiveServiceImpl._getCachedPage<CategoryModel>(
        cacheKey: "categories$cacheKey",
      );

  @override
  Future<void> clearCachedPage(String cacheKey) =>
      _hiveServiceImpl._clearCachedPage(cacheKey: "categories$cacheKey");
}

class BannersPaginatedCache<BannerModel> extends IPaginatedCache<BannerModel> {
  final HiveServiceImpl _hiveServiceImpl;

  BannersPaginatedCache(this._hiveServiceImpl);

  @override
  Future<void> cachePage(List<BannerModel> items, {String? cacheKey}) =>
      _hiveServiceImpl._cachePage(items, cacheKey: "banners$cacheKey");

  @override
  Future<List<BannerModel>> getCachedPage({String? cacheKey}) =>
      _hiveServiceImpl._getCachedPage<BannerModel>(
        cacheKey: "banners$cacheKey",
      );

  @override
  Future<void> clearCachedPage(String cacheKey) =>
      _hiveServiceImpl._clearCachedPage(cacheKey: "banners$cacheKey");
}

class ProductsPaginatedCache<SearchModel> extends IPaginatedCache<SearchModel> {
  final HiveServiceImpl _hiveServiceImpl;

  ProductsPaginatedCache(this._hiveServiceImpl);

  @override
  Future<void> cachePage(List<SearchModel> items, {String? cacheKey}) =>
      _hiveServiceImpl._cachePage(items, cacheKey: "products$cacheKey");

  @override
  Future<List<SearchModel>> getCachedPage({String? cacheKey}) =>
      _hiveServiceImpl._getCachedPage<SearchModel>(
        cacheKey: "products$cacheKey",
      );

  @override
  Future<void> clearCachedPage(String cacheKey) =>
      _hiveServiceImpl._clearCachedPage(cacheKey: "products$cacheKey");
}

class CataogryItemsPaginatedCache<CatagoryItemModel>
    extends IPaginatedCache<CatagoryItemModel> {
  final HiveServiceImpl _hiveServiceImpl;

  CataogryItemsPaginatedCache(this._hiveServiceImpl);

  @override
  Future<void> cachePage(List<CatagoryItemModel> items, {String? cacheKey}) =>
      _hiveServiceImpl._cachePage(items, cacheKey: "category_items$cacheKey");

  @override
  Future<List<CatagoryItemModel>> getCachedPage({String? cacheKey}) =>
      _hiveServiceImpl._getCachedPage<CatagoryItemModel>(
        cacheKey: "category_items$cacheKey",
      );

  @override
  Future<void> clearCachedPage(String cacheKey) =>
      _hiveServiceImpl._clearCachedPage(cacheKey: "category_items$cacheKey");
}

class SupplierProductsPaginatedCache<ProductModel>
    extends IPaginatedCache<ProductModel> {
  final HiveServiceImpl _hiveServiceImpl;

  SupplierProductsPaginatedCache(this._hiveServiceImpl);

  @override
  Future<void> cachePage(List<ProductModel> items, {String? cacheKey}) =>
      _hiveServiceImpl._cachePage(items, cacheKey: "products$cacheKey");

  @override
  Future<List<ProductModel>> getCachedPage({String? cacheKey}) =>
      _hiveServiceImpl._getCachedPage<ProductModel>(
        cacheKey: "products$cacheKey",
      );

  @override
  Future<void> clearCachedPage(String cacheKey) =>
      _hiveServiceImpl._clearCachedPage(cacheKey: "products$cacheKey");
}

class SuppliersPaginatedCache<SupplierProfileModel>
    extends IPaginatedCache<SupplierProfileModel> {
  final HiveServiceImpl _hiveServiceImpl;

  SuppliersPaginatedCache(this._hiveServiceImpl);

  @override
  Future<void> cachePage(
    List<SupplierProfileModel> items, {
    String? cacheKey,
  }) => _hiveServiceImpl._cachePage(items, cacheKey: "suppliers$cacheKey");

  @override
  Future<List<SupplierProfileModel>> getCachedPage({String? cacheKey}) =>
      _hiveServiceImpl._getCachedPage<SupplierProfileModel>(
        cacheKey: "suppliers$cacheKey",
      );

  @override
  Future<void> clearCachedPage(String cacheKey) =>
      _hiveServiceImpl._clearCachedPage(cacheKey: "suppliers$cacheKey");
}

class PurchasesPaginatedCache<PurchasesModel>
    extends IPaginatedCache<PurchasesModel> {
  final HiveServiceImpl _hiveServiceImpl;

  PurchasesPaginatedCache(this._hiveServiceImpl);

  @override
  Future<void> cachePage(List<PurchasesModel> items, {String? cacheKey}) =>
      _hiveServiceImpl._cachePage(items, cacheKey: "purchases$cacheKey");

  @override
  Future<List<PurchasesModel>> getCachedPage({String? cacheKey}) =>
      _hiveServiceImpl._getCachedPage<PurchasesModel>(
        cacheKey: "purchases$cacheKey",
      );

  @override
  Future<void> clearCachedPage(String cacheKey) =>
      _hiveServiceImpl._clearCachedPage(cacheKey: "purchases$cacheKey");
}
class StationsPaginatedCache<StationsModel> extends IPaginatedCache<StationsModel> {
  final HiveServiceImpl _hiveServiceImpl;
  StationsPaginatedCache(this._hiveServiceImpl);
  @override
  Future<void> cachePage(List<StationsModel> items, {String? cacheKey}) =>
      _hiveServiceImpl._cachePage(items, cacheKey: "stations$cacheKey");

  @override
  Future<List<StationsModel>> getCachedPage({String? cacheKey}) =>
      _hiveServiceImpl._getCachedPage<StationsModel>(cacheKey: "stations$cacheKey");

  @override
  Future<void> clearCachedPage(String cacheKey)  => _hiveServiceImpl._clearCachedPage(cacheKey: "stations$cacheKey");
}

class CompanyPaginatedCache<CompanyModel> extends IPaginatedCache<CompanyModel> {
  final HiveServiceImpl _hiveServiceImpl;
  CompanyPaginatedCache(this._hiveServiceImpl);
  @override
  Future<void> cachePage(List<CompanyModel> items, {String? cacheKey}) =>
      _hiveServiceImpl._cachePage(items, cacheKey: "company$cacheKey");

  @override
  Future<List<CompanyModel>> getCachedPage({String? cacheKey}) =>
      _hiveServiceImpl._getCachedPage<CompanyModel>(cacheKey: "company$cacheKey");

  @override
  Future<void> clearCachedPage(String cacheKey) =>
      _hiveServiceImpl._clearCachedPage(cacheKey: "company$cacheKey");
}
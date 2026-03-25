class StorageService {
  const StorageService();

  Future<String> uploadProductImage(String path) async {
    // In SQLite-only mode, we keep local asset paths and don't upload.
    return path;
  }
}

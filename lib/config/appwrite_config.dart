class AppwriteConfig {
  static const String endpoint = String.fromEnvironment(
    'APPWRITE_ENDPOINT',
    defaultValue: 'https://nyc.cloud.appwrite.io/v1',
  );

  static const String projectId = String.fromEnvironment(
    'APPWRITE_PROJECT_ID',
    defaultValue: '6b285e190003a380b67a',
  );

  static const String databaseId = String.fromEnvironment(
    'APPWRITE_DATABASE_ID',
    defaultValue: 'tienda',
  );

  static const String storageBucketId = String.fromEnvironment(
    'APPWRITE_STORAGE_BUCKET_ID',
    defaultValue: 'imagenes',
  );

  static const String usuariosCollectionId = String.fromEnvironment(
    'APPWRITE_USUARIOS_COLLECTION_ID',
    defaultValue: 'usuarios',
  );

  static const String productosCollectionId = String.fromEnvironment(
    'APPWRITE_PRODUCTOS_COLLECTION_ID',
    defaultValue: 'productos',
  );

  static const String pedidosCollectionId = String.fromEnvironment(
    'APPWRITE_PEDIDOS_COLLECTION_ID',
    defaultValue: 'pedidos',
  );

  static const String sesionesCollectionId = String.fromEnvironment(
    'APPWRITE_SESIONES_COLLECTION_ID',
    defaultValue: 'sesiones',
  );

  static const String negociosCollectionId = String.fromEnvironment(
    'APPWRITE_NEGOCIOS_COLLECTION_ID',
    defaultValue: 'negocios',
  );

  static bool get isConfigured =>
      projectId.isNotEmpty && databaseId.isNotEmpty && storageBucketId.isNotEmpty;
}

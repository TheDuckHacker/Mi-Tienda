class AppwriteConfig {
  static const String endpoint = String.fromEnvironment(
    'APPWRITE_ENDPOINT',
    defaultValue: 'https://nyc.cloud.appwrite.io/v1',
  );

  static const String projectId = String.fromEnvironment(
    'APPWRITE_PROJECT_ID',
    defaultValue: '6929b57900295f4dee43',
  );

  static const String databaseId = String.fromEnvironment(
    'APPWRITE_DATABASE_ID',
    defaultValue: '6929b7bb002d30d165c6',
  );

  static const String storageBucketId = String.fromEnvironment(
    'APPWRITE_STORAGE_BUCKET_ID',
    defaultValue: '6929cb0a0003e85954ee',
  );

  static const String usuariosCollectionId = String.fromEnvironment(
    'APPWRITE_USUARIOS_COLLECTION_ID',
    defaultValue: '692f301e48db6e88ae23',
  );

  static const String productosCollectionId = String.fromEnvironment(
    'APPWRITE_PRODUCTOS_COLLECTION_ID',
    defaultValue: '692f3025f1db0296857b',
  );

  static const String pedidosCollectionId = String.fromEnvironment(
    'APPWRITE_PEDIDOS_COLLECTION_ID',
    defaultValue: '692f302fc0775e183b7f',
  );

  static const String sesionesCollectionId = String.fromEnvironment(
    'APPWRITE_SESIONES_COLLECTION_ID',
    defaultValue: 'sesiones',
  );

  // Email del administrador. Bootstrap temporal hasta migrar a roles
  // multi-tenant. El usuario que inicie sesión con este email es
  // promovido a rol "admin" automáticamente.
  static const String adminEmail = String.fromEnvironment(
    'ADMIN_EMAIL',
    defaultValue: 'admin@jichi.com',
  );

  static bool get isConfigured =>
      projectId.isNotEmpty && databaseId.isNotEmpty && storageBucketId.isNotEmpty;
}

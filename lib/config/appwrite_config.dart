class AppwriteConfig {
  static const String endpoint = 'https://nyc.cloud.appwrite.io/v1';
  static const String projectId = '6929b57900295f4dee43';
  static const String databaseId = '6929b7bb002d30d165c6';
  static const String storageBucketId = '6929cb0a0003e85954ee';
  static const String usuariosCollectionId = '692f301e48db6e88ae23';
  static const String productosCollectionId = '692f3025f1db0296857b';
  static const String pedidosCollectionId = '692f302fc0775e183b7f';
  static const String sesionesCollectionId = 'sesiones'; // Necesitarás crear esta colección en Appwrite
  
  static bool get isConfigured {
    return projectId != 'TU_PROJECT_ID_AQUI' &&
           databaseId != 'TU_DATABASE_ID_AQUI' &&
           storageBucketId != 'TU_BUCKET_ID_AQUI';
  }
}

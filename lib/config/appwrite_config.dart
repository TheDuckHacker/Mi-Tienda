/// Configuración de Appwrite
/// 
/// IMPORTANTE: Reemplaza estos valores con tus credenciales de Appwrite
/// Puedes obtenerlas en: https://cloud.appwrite.io → Tu Proyecto → Settings → API
class AppwriteConfig {
  // Endpoint de Appwrite Cloud
  // Si usas self-hosted, cambia esta URL por la de tu servidor
  static const String endpoint = 'https://nyc.cloud.appwrite.io/v1';
  
  // Project ID - Proyecto: Mi Tienda
  static const String projectId = '6929b57900295f4dee43';
  
  // Database ID - Base de datos: mi-tienda-db
  static const String databaseId = '6929b7bb002d30d165c6';
  
  // Storage Bucket ID - Bucket: productos-imagenes
  static const String storageBucketId = '6929cb0a0003e85954ee';
  
  // Collection IDs - IDs reales de Appwrite
  static const String usuariosCollectionId = '692f301e48db6e88ae23';
  static const String productosCollectionId = '692f3025f1db0296857b';
  static const String pedidosCollectionId = '692f302fc0775e183b7f';
  
  // Verificar que la configuración esté completa
  static bool get isConfigured {
    return projectId != 'TU_PROJECT_ID_AQUI' &&
           databaseId != 'TU_DATABASE_ID_AQUI' &&
           storageBucketId != 'TU_BUCKET_ID_AQUI';
  }
}


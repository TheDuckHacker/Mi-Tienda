import 'package:appwrite/appwrite.dart';
import '../config/appwrite_config.dart';
import '../infrestructure/services/appwrite_service.dart';

/// Script para probar la conexión con Appwrite y obtener información de las colecciones
Future<void> testAppwriteConnection() async {
  print('🔍 Probando conexión con Appwrite...\n');
  
  try {
    // Inicializar Appwrite
    await AppwriteService.initialize();
    print('✅ Appwrite inicializado correctamente\n');
    
    // Intentar obtener información de las colecciones
    print('📡 Intentando obtener información de las colecciones...\n');
    
    // Nota: No podemos listar colecciones directamente desde el cliente
    // sin autenticación, pero podemos intentar acceder a documentos específicos
    // para verificar que las colecciones existen
    
    // Probar conexión con usuarios
    print('📦 Probando colección: usuarios');
    print('   Collection ID configurado: ${AppwriteConfig.usuariosCollectionId}');
    try {
      // Intentar listar documentos (esto fallará si el ID es incorrecto)
      final usuarios = await AppwriteService.databases.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.usuariosCollectionId,
        queries: [Query.limit(1)],
      );
      print('   ✅ Conexión exitosa - Colección encontrada');
      print('   📊 Documentos encontrados: ${usuarios.total}');
    } catch (e) {
      if (e is AppwriteException) {
        if (e.code == 404) {
          print('   ❌ Error 404: Colección no encontrada');
          print('   ⚠️  El Collection ID "${AppwriteConfig.usuariosCollectionId}" es incorrecto');
          print('   💡 Necesitas obtener el ID real desde Appwrite Console');
        } else {
          print('   ⚠️  Error ${e.code}: ${e.message}');
        }
      } else {
        print('   ❌ Error: $e');
      }
    }
    
    print('');
    
    // Probar conexión con productos
    print('📦 Probando colección: productos');
    print('   Collection ID configurado: ${AppwriteConfig.productosCollectionId}');
    try {
      final productos = await AppwriteService.databases.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.productosCollectionId,
        queries: [Query.limit(1)],
      );
      print('   ✅ Conexión exitosa - Colección encontrada');
      print('   📊 Documentos encontrados: ${productos.total}');
    } catch (e) {
      if (e is AppwriteException) {
        if (e.code == 404) {
          print('   ❌ Error 404: Colección no encontrada');
          print('   ⚠️  El Collection ID "${AppwriteConfig.productosCollectionId}" es incorrecto');
          print('   💡 Necesitas obtener el ID real desde Appwrite Console');
        } else {
          print('   ⚠️  Error ${e.code}: ${e.message}');
        }
      } else {
        print('   ❌ Error: $e');
      }
    }
    
    print('');
    
    // Probar conexión con pedidos
    print('📦 Probando colección: pedidos');
    print('   Collection ID configurado: ${AppwriteConfig.pedidosCollectionId}');
    try {
      final pedidos = await AppwriteService.databases.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.pedidosCollectionId,
        queries: [Query.limit(1)],
      );
      print('   ✅ Conexión exitosa - Colección encontrada');
      print('   📊 Documentos encontrados: ${pedidos.total}');
    } catch (e) {
      if (e is AppwriteException) {
        if (e.code == 404) {
          print('   ❌ Error 404: Colección no encontrada');
          print('   ⚠️  El Collection ID "${AppwriteConfig.pedidosCollectionId}" es incorrecto');
          print('   💡 Necesitas obtener el ID real desde Appwrite Console');
        } else {
          print('   ⚠️  Error ${e.code}: ${e.message}');
        }
      } else {
        print('   ❌ Error: $e');
      }
    }
    
    print('');
    print('📋 RESUMEN:');
    print('   Endpoint: ${AppwriteConfig.endpoint}');
    print('   Project ID: ${AppwriteConfig.projectId}');
    print('   Database ID: ${AppwriteConfig.databaseId}');
    print('   Storage Bucket ID: ${AppwriteConfig.storageBucketId}');
    print('');
    print('💡 Si alguna colección muestra error 404:');
    print('   1. Ve a: https://cloud.appwrite.io');
    print('   2. Inicia sesión');
    print('   3. Ve a: Databases → mi-tienda-db → Collections');
    print('   4. Haz clic en la colección');
    print('   5. Copia el "Collection ID"');
    print('   6. Actualiza lib/config/appwrite_config.dart');
    
  } catch (e) {
    print('❌ Error general: $e');
  }
}









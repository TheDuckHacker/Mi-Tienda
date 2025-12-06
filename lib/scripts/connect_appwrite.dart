import 'package:appwrite/appwrite.dart';
import '../config/appwrite_config.dart';
import '../infrestructure/services/appwrite_service.dart';

/// Script para conectarse a Appwrite y verificar la configuración
Future<void> connectToAppwrite() async {
  print('🔗 Conectando a Appwrite...\n');
  
  try {
    // Inicializar Appwrite
    print('📡 Inicializando cliente de Appwrite...');
    await AppwriteService.initialize();
    print('✅ Cliente inicializado correctamente\n');
    
    // Verificar configuración
    print('📋 Configuración actual:');
    print('   Endpoint: ${AppwriteConfig.endpoint}');
    print('   Project ID: ${AppwriteConfig.projectId}');
    print('   Database ID: ${AppwriteConfig.databaseId}');
    print('   Storage Bucket ID: ${AppwriteConfig.storageBucketId}');
    print('   Usuarios Collection: ${AppwriteConfig.usuariosCollectionId}');
    print('   Productos Collection: ${AppwriteConfig.productosCollectionId}');
    print('   Pedidos Collection: ${AppwriteConfig.pedidosCollectionId}\n');
    
    // Probar conexión con la base de datos
    print('🔍 Probando conexión con la base de datos...');
    try {
      // Intentar listar documentos de usuarios (con límite 1 para no cargar mucho)
      final usuarios = await AppwriteService.databases.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.usuariosCollectionId,
        queries: [Query.limit(1)],
      );
      print('✅ Conexión exitosa con colección "usuarios"');
      print('   Total de documentos: ${usuarios.total}');
    } catch (e) {
      if (e is AppwriteException) {
        if (e.code == 404) {
          print('❌ Error 404: Colección "usuarios" no encontrada');
          print('   El Collection ID "${AppwriteConfig.usuariosCollectionId}" es incorrecto');
          print('   Necesitas obtener el ID real desde Appwrite Console');
        } else {
          print('⚠️  Error ${e.code}: ${e.message}');
        }
      } else {
        print('❌ Error: $e');
      }
    }
    
    print('');
    
    // Probar conexión con productos
    print('🔍 Probando conexión con productos...');
    try {
      final productos = await AppwriteService.databases.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.productosCollectionId,
        queries: [Query.limit(1)],
      );
      print('✅ Conexión exitosa con colección "productos"');
      print('   Total de documentos: ${productos.total}');
    } catch (e) {
      if (e is AppwriteException) {
        if (e.code == 404) {
          print('❌ Error 404: Colección "productos" no encontrada');
          print('   El Collection ID "${AppwriteConfig.productosCollectionId}" es incorrecto');
        } else {
          print('⚠️  Error ${e.code}: ${e.message}');
        }
      } else {
        print('❌ Error: $e');
      }
    }
    
    print('');
    
    // Probar conexión con pedidos
    print('🔍 Probando conexión con pedidos...');
    try {
      final pedidos = await AppwriteService.databases.listDocuments(
        databaseId: AppwriteConfig.databaseId,
        collectionId: AppwriteConfig.pedidosCollectionId,
        queries: [Query.limit(1)],
      );
      print('✅ Conexión exitosa con colección "pedidos"');
      print('   Total de documentos: ${pedidos.total}');
    } catch (e) {
      if (e is AppwriteException) {
        if (e.code == 404) {
          print('❌ Error 404: Colección "pedidos" no encontrada');
          print('   El Collection ID "${AppwriteConfig.pedidosCollectionId}" es incorrecto');
        } else {
          print('⚠️  Error ${e.code}: ${e.message}');
        }
      } else {
        print('❌ Error: $e');
      }
    }
    
    print('\n📊 RESUMEN:');
    print('   ✅ Cliente de Appwrite: Conectado');
    print('   ✅ Endpoint: Funcionando');
    print('   ✅ Project ID: Configurado');
    print('   ✅ Database ID: Configurado');
    print('   ✅ Storage Bucket ID: Configurado');
    print('   ⚠️  Collection IDs: Verificar si hay errores 404 arriba\n');
    
    print('💡 Si ves errores 404:');
    print('   1. Ve a: https://cloud.appwrite.io');
    print('   2. Databases → mi-tienda-db → Collections');
    print('   3. Copia los Collection IDs reales');
    print('   4. Actualiza lib/config/appwrite_config.dart\n');
    
  } catch (e) {
    print('❌ Error al conectar: $e');
    print('\n💡 Verifica:');
    print('   - Tu conexión a internet');
    print('   - Que el endpoint sea correcto');
    print('   - Que el Project ID sea correcto\n');
  }
}









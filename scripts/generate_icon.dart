// ignore_for_file: avoid_print
// Script de línea de comandos para generar el ícono de la app; usa print como salida.
import 'dart:io';
import 'package:image/image.dart' as img;

void main() {
  try {
    // Crear directorio si no existe
    final dir = Directory('assets/icon');
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }

    // Crear una imagen de 1024x1024 (tamaño estándar para iconos)
    final image = img.Image(width: 1024, height: 1024);
    
    // Rellenar con color de fondo rojo (#C62828)
    final backgroundColor = img.ColorRgb8(198, 40, 40);
    img.fill(image, color: backgroundColor);
    
    // Dibujar un icono de tienda simple (blanco sobre fondo rojo)
    final storeColor = img.ColorRgb8(255, 255, 255);
    
    // Base de la tienda (rectángulo más grande y centrado)
    img.fillRect(
      image,
      x1: 280,
      y1: 480,
      x2: 744,
      y2: 880,
      color: storeColor,
    );
    
    // Techo de la tienda (triángulo)
    final points = [
      img.Point(280, 480),
      img.Point(744, 480),
      img.Point(512, 240),
    ];
    img.fillPolygon(image, vertices: points, color: storeColor);
    
    // Awning/Toldo con rayas verticales (como en la imagen)
    // Dibujar 4 rayas verticales en el techo
    for (int i = 0; i < 4; i++) {
      final xStart = 320 + (i * 120);
      img.fillRect(
        image,
        x1: xStart,
        y1: 240,
        x2: xStart + 40,
        y2: 480,
        color: backgroundColor,
      );
    }
    
    // Puerta central
    img.fillRect(
      image,
      x1: 460,
      y1: 600,
      x2: 564,
      y2: 880,
      color: backgroundColor,
    );
    
    // Ventanas laterales
    img.fillRect(
      image,
      x1: 320,
      y1: 600,
      x2: 400,
      y2: 680,
      color: backgroundColor,
    );
    img.fillRect(
      image,
      x1: 624,
      y1: 600,
      x2: 704,
      y2: 680,
      color: backgroundColor,
    );
    
    // Guardar la imagen
    final pngBytes = img.encodePng(image);
    final file = File('assets/icon/app_icon.png');
    file.writeAsBytesSync(pngBytes);
    print('✅ Icono principal creado: ${file.path}');
    
    // Crear también el icono foreground para adaptive icon (transparente)
    // Usar formato RGBA para soportar transparencia
    final foreground = img.Image(width: 1024, height: 1024, numChannels: 4);
    
    // El fondo es transparente por defecto, solo dibujar el icono blanco
    // Base de la tienda
    img.fillRect(
      foreground,
      x1: 280,
      y1: 480,
      x2: 744,
      y2: 880,
      color: storeColor,
    );
    
    // Techo de la tienda
    final foregroundPoints = [
      img.Point(280, 480),
      img.Point(744, 480),
      img.Point(512, 240),
    ];
    img.fillPolygon(foreground, vertices: foregroundPoints, color: storeColor);
    
    // Awning/Toldo con rayas verticales (dejar transparente, se verá el fondo rojo)
    // No dibujar nada aquí, el fondo rojo se verá a través
    
    // Puerta central (dejar transparente)
    // No dibujar, el fondo rojo se verá
    
    // Ventanas laterales (dejar transparente)
    // No dibujar, el fondo rojo se verá
    
    final foregroundPngBytes = img.encodePng(foreground);
    final foregroundFile = File('assets/icon/app_icon_foreground.png');
    foregroundFile.writeAsBytesSync(foregroundPngBytes);
    print('✅ Icono foreground creado: ${foregroundFile.path}');
    print('✅ Iconos generados exitosamente en assets/icon/');
  } catch (e, stackTrace) {
    print('❌ Error generando iconos: $e');
    print('Stack trace: $stackTrace');
    exit(1);
  }
}


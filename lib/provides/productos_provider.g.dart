// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'productos_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(Productos)
const productosProvider = ProductosProvider._();

final class ProductosProvider
    extends $AsyncNotifierProvider<Productos, List<Producto>> {
  const ProductosProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productosProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productosHash();

  @$internal
  @override
  Productos create() => Productos();
}

String _$productosHash() => r'79eb47ee1b9ef347a4cc4d544690c193a0adf07e';

abstract class _$Productos extends $AsyncNotifier<List<Producto>> {
  FutureOr<List<Producto>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final created = build();
    final ref = this.ref as $Ref<AsyncValue<List<Producto>>, List<Producto>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<Producto>>, List<Producto>>,
              AsyncValue<List<Producto>>,
              Object?,
              Object?
            >;
    element.handleValue(ref, created);
  }
}

@ProviderFor(precioGemini)
const precioGeminiProvider = PrecioGeminiFamily._();

final class PrecioGeminiProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, dynamic>>,
          Map<String, dynamic>,
          FutureOr<Map<String, dynamic>>
        >
    with
        $FutureModifier<Map<String, dynamic>>,
        $FutureProvider<Map<String, dynamic>> {
  const PrecioGeminiProvider._({
    required PrecioGeminiFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'precioGeminiProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$precioGeminiHash();

  @override
  String toString() {
    return r'precioGeminiProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Map<String, dynamic>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Map<String, dynamic>> create(Ref ref) {
    final argument = this.argument as String;
    return precioGemini(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PrecioGeminiProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$precioGeminiHash() => r'0369a9cb7d76eb8a9063e26099e592ac3976498c';

final class PrecioGeminiFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Map<String, dynamic>>, String> {
  const PrecioGeminiFamily._()
    : super(
        retry: null,
        name: r'precioGeminiProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  PrecioGeminiProvider call(String nombreProducto) =>
      PrecioGeminiProvider._(argument: nombreProducto, from: this);

  @override
  String toString() => r'precioGeminiProvider';
}

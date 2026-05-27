// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recetas_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(recetas)
const recetasProvider = RecetasProvider._();

final class RecetasProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Receta>>,
          List<Receta>,
          FutureOr<List<Receta>>
        >
    with $FutureModifier<List<Receta>>, $FutureProvider<List<Receta>> {
  const RecetasProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recetasProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recetasHash();

  @$internal
  @override
  $FutureProviderElement<List<Receta>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Receta>> create(Ref ref) {
    return recetas(ref);
  }
}

String _$recetasHash() => r'518e40d49b2892f0dc7d736f5dfe23c1fe41ebab';

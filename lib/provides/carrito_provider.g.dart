// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'carrito_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(Carrito)
const carritoProvider = CarritoProvider._();

final class CarritoProvider
    extends $NotifierProvider<Carrito, List<CarritoItem>> {
  const CarritoProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'carritoProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$carritoHash();

  @$internal
  @override
  Carrito create() => Carrito();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<CarritoItem> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<CarritoItem>>(value),
    );
  }
}

String _$carritoHash() => r'4d18b7434bd6d5dc6b1d48977c189c88ca8b75c2';

abstract class _$Carrito extends $Notifier<List<CarritoItem>> {
  List<CarritoItem> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final created = build();
    final ref = this.ref as $Ref<List<CarritoItem>, List<CarritoItem>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<CarritoItem>, List<CarritoItem>>,
              List<CarritoItem>,
              Object?,
              Object?
            >;
    element.handleValue(ref, created);
  }
}

@ProviderFor(carritoTotal)
const carritoTotalProvider = CarritoTotalProvider._();

final class CarritoTotalProvider
    extends $FunctionalProvider<double, double, double>
    with $Provider<double> {
  const CarritoTotalProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'carritoTotalProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$carritoTotalHash();

  @$internal
  @override
  $ProviderElement<double> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  double create(Ref ref) {
    return carritoTotal(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(double value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<double>(value),
    );
  }
}

String _$carritoTotalHash() => r'6083e941028ccc2bc93e816daec3a530a150708b';

@ProviderFor(carritoCantidadItems)
const carritoCantidadItemsProvider = CarritoCantidadItemsProvider._();

final class CarritoCantidadItemsProvider
    extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  const CarritoCantidadItemsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'carritoCantidadItemsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$carritoCantidadItemsHash();

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    return carritoCantidadItems(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$carritoCantidadItemsHash() =>
    r'b8af64125e63e4f432df180302b886d7ce97c589';

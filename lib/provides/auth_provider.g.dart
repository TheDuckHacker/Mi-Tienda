

part of 'auth_provider.dart';






@ProviderFor(Auth)
const authProvider = AuthProvider._();

final class AuthProvider extends $NotifierProvider<Auth, Usuario?> {
  const AuthProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authHash();

  @$internal
  @override
  Auth create() => Auth();

  Override overrideWithValue(Usuario? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Usuario?>(value),
    );
  }
}

String _$authHash() => r'7339a58b54bd8cef6e9e5f9c9ccfdebdbfa83126';

abstract class _$Auth extends $Notifier<Usuario?> {
  Usuario? build();
  @$mustCallSuper
  @override
  void runBuild() {
    final created = build();
    final ref = this.ref as $Ref<Usuario?, Usuario?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Usuario?, Usuario?>,
              Usuario?,
              Object?,
              Object?
            >;
    element.handleValue(ref, created);
  }
}

import 'package:meta/meta_meta.dart';

/// Exposes the class's annotated methods to each named JavaScript handler.
/// Instances and their dependencies are supplied by the module's caller.
@Target({TargetKind.classType})
class BridgeApi {
  const BridgeApi({required this.handlers});

  final List<String> handlers;
}

/// Routes a JS key to a public instance method taking zero arguments or one
/// positional Object? argument. Decode and validate business data in the method.
@Target({TargetKind.method})
class BridgeMethod {
  const BridgeMethod(this.key);

  final String key;
}

/// Generates <ClassName>Bindings in the library's .g.dart part.
/// List API types explicitly to define the module's exposure boundary.
@Target({TargetKind.classType})
class BridgeModule {
  const BridgeModule({required this.apis});

  final List<Type> apis;
}

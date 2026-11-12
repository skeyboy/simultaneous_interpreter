# Bridge generator

Build-time registration for `interpreter_web_bridge` using `source_gen` and
`build_runner`. Add this package and `build_runner` as dev dependencies of the
package declaring bridge modules.

Annotate API classes with `@BridgeApi(handlers: [...])`, public instance methods
with `@BridgeMethod('key')`, and a module class with
`@BridgeModule(apis: [FirstApi, SecondApi])`. Import the API types and the bridge
runtime, then declare `part '<source>.g.dart';` in the module library.

Run `dart run build_runner build` in that package, or `dart run tool/generate.dart`
from this repository root. Instantiate `<ModuleName>Bindings` with API instances
and call `registerInto` on a per-WebView registry. `createDispatcher` can create
one named endpoint. Services remain constructor-injected by the caller.

Only annotated, directly declared methods are exposed. Methods accept zero
arguments or one positional `Object?` argument and may return synchronous,
Future, FutureOr, or void results. Validate/decode data in the API method.
Generic API classes/methods, abstract/static/private routes, and inherited route
annotations are rejected with source diagnostics. Explicit module composition
supports imported and prefixed API types without scanning unrelated packages.

The generator validates conflicts within each handler, merges APIs targeting the
same handler, and leaves dispatch, error handling, observation, and transport
lifecycle to the existing runtime. See [bridge documentation](../../docs/bridge.md)
for the full usage contract.

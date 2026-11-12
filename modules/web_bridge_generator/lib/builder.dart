import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'src/bridge_generator.dart';

Builder bridgeBuilder(BuilderOptions options) => SharedPartBuilder([
  BridgeApiValidator(),
  BridgeModuleGenerator(),
], 'bridge');

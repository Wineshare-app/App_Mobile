import 'package:commun/commun.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'installCrashHandlers : les deux gestionnaires appellent les enregistreurs',
    () {
      final previousFlutterOnError = FlutterError.onError;
      final previousPlatformOnError = PlatformDispatcher.instance.onError;
      addTearDown(() {
        FlutterError.onError = previousFlutterOnError;
        PlatformDispatcher.instance.onError = previousPlatformOnError;
      });

      final flutterErrors = <FlutterErrorDetails>[];
      final fatalErrors = <(Object, StackTrace)>[];

      installCrashHandlers(
        recordFlutterError: flutterErrors.add,
        recordFatalError: (error, stack) => fatalErrors.add((error, stack)),
      );

      final details = FlutterErrorDetails(exception: StateError('rendu'));
      FlutterError.onError!(details);
      expect(flutterErrors, [details]);
      expect(fatalErrors, isEmpty);

      final stack = StackTrace.current;
      final handled = PlatformDispatcher.instance.onError!(
        StateError('async'),
        stack,
      );
      expect(handled, isTrue);
      expect(fatalErrors, hasLength(1));
      expect(fatalErrors.single.$1, isA<StateError>());
      expect(fatalErrors.single.$2, same(stack));
      expect(flutterErrors, [details]);
    },
  );
}

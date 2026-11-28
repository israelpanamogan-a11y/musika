import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:musika/core/router/app_router.dart';
import 'package:musika/core/widgets/musika_widgets.dart';

void main() {
  test('routes share the connected fade-and-slide transition', () {
    final page = musikaTransitionPage(
      const ValueKey('/dashboard'),
      const SizedBox(),
    ) as CustomTransitionPage<void>;

    expect(page.key, const ValueKey('/dashboard'));
    expect(page.transitionDuration, const Duration(milliseconds: 350));
    expect(page.reverseTransitionDuration, const Duration(milliseconds: 200));
  });

  testWidgets('a card rises on hover and settles back when the pointer leaves',
      (tester) async {
    const cardKey = Key('card');
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Center(
          child: HoverLift(child: SizedBox(key: cardKey, width: 160, height: 90)),
        ),
      ),
    ));

    Transform transformOf() => tester.widget<Transform>(
          find.descendant(
            of: find.byType(HoverLift),
            matching: find.byType(Transform),
          ),
        );

    expect(transformOf().transform.getTranslation().y, 0);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);

    await mouse.moveTo(tester.getCenter(find.byKey(cardKey)));
    await tester.pumpAndSettle();
    expect(transformOf().transform.getTranslation().y, lessThan(0));

    await mouse.moveTo(const Offset(1, 1));
    await tester.pumpAndSettle();
    expect(transformOf().transform.getTranslation().y, 0);
  });
}

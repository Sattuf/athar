import 'dart:math';

import 'package:athar/features/kids/presentation/kids_home_screen.dart';
import 'package:athar/features/kids/presentation/order_game_screen.dart';
import 'package:athar/features/kids/presentation/walk_game_screen.dart';
import 'package:athar/features/parents/presentation/parent_gate.dart';
import 'package:athar_content/athar_content.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('order game: wrong slots and stars', () {
    expect(wrongSlots([0, 2, 4, 6], [0, 2, 4, 6]), isEmpty);
    expect(wrongSlots([2, 0, 4, null], [0, 2, 4, 6]), [0, 1, 3]);
    expect([1, 2, 3, 9].map(starsForAttempts), [3, 2, 1, 1]);
  });

  test('walk game keeps first and last station and spreads seven', () {
    final all = [for (var i = 1; i <= 21; i++) RouteStation(order: i, names: ['$i'])];
    final w = walkStations(all);
    expect(w, hasLength(7));
    expect(w.first.order, 1);
    expect(w.last.order, 21);
    expect(walkStations(all.take(4).toList()), hasLength(4));
  });

  test('next scene is the first not completed', () {
    expect(nextSceneIndex(['a', 'b', 'c'], {'a'}), 1);
    expect(nextSceneIndex(['a', 'b', 'c'], {'a', 'b', 'c'}), 0);
  });

  test('parent gate: questions are in words, answers are right, and they vary', () {
    final seen = <String>{};
    final r = Random(1);
    for (var i = 0; i < 50; i++) {
      final q = GateQuestion.random(r);
      seen.add(q.text);
      expect(q.text, isNot(matches(RegExp(r'\d'))));
      expect(q.answer, inInclusiveRange(4, 81));
    }
    expect(seen.length, greaterThan(20));
  });
}

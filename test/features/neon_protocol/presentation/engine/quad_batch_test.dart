import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/quad_batch.dart';

void main() {
  test('only a row may shift its texture from edge to edge', () {
    void add({required bool alongRow}) => QuadBatch(1).add(
      0,
      0,
      1,
      1,
      u0: 0,
      v0: 0,
      u1: 1,
      v1: 1,
      color: 0,
      alongRow: alongRow,
      vDown: 1,
    );
    expect(() => add(alongRow: true), returnsNormally);
    expect(() => add(alongRow: false), throwsAssertionError);
  });
}

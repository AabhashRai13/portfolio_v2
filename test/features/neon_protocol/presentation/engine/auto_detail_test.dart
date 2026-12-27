import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/auto_detail.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';

void main() {
  const onTime = 1 / 60;
  const late = 1 / 20;

  AutoDetail after(Iterable<double> frames) {
    final auto = AutoDetail();
    frames.forEach(auto.frameTook);
    return auto;
  }

  test('starts with the most detail and keeps it while frames are on time', () {
    expect(AutoDetail().detail, RenderDetail.finest);
    expect(after(List.filled(600, onTime)).detail, RenderDetail.finest);
  });

  test('a few late frames cost nothing', () {
    final hitches = [
      for (var frame = 0; frame < 600; frame++)
        if (frame % 10 == 0) late else onTime,
    ];
    expect(after(hitches).detail, RenderDetail.finest);
  });

  test('gives up a level for each stretch of mostly late frames', () {
    expect(after(List.filled(60, late)).detail, RenderDetail.finest);
    expect(after(List.filled(100, late)).detail, RenderDetail.high);
    expect(after(List.filled(200, late)).detail, RenderDetail.medium);
    expect(after(List.filled(300, late)).detail, RenderDetail.low);
    expect(after(List.filled(2000, late)).detail, RenderDetail.low);
  });

  test('the glow is the first thing to go, and nothing else with it', () {
    expect(RenderDetail.finest.glows, isTrue);
    expect(RenderDetail.high.glows, isFalse);
    expect(RenderDetail.high.rayCount, RenderDetail.finest.rayCount);
    expect(RenderDetail.high.floorRows, RenderDetail.finest.floorRows);
  });

  test('never takes detail back, which would only bring the late frames '
      'back', () {
    final recovered = [...List.filled(100, late), ...List.filled(600, onTime)];
    expect(after(recovered).detail, RenderDetail.high);
  });
}

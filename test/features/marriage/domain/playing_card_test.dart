import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/marriage/domain/entities/playing_card.dart';

import '../marriage_fakes.dart';

void main() {
  test('a card number says its suit and rank, whichever deck it is from', () {
    final first = card('10H');
    final third = PlayingCard(first.id + 2 * PlayingCard.faces);

    expect(first.suit, Suit.hearts);
    expect(first.rankLabel, '10');
    expect(third.face, first.face);
    expect(third, isNot(first));
  });

  test('the tiplu names the jokers around it', () {
    final jokers = Jokers(card('7H'));

    expect(jokers.roleOf(card('7H')), JokerRole.tiplu);
    expect(jokers.roleOf(card('8H')), JokerRole.poplu);
    expect(jokers.roleOf(card('6H')), JokerRole.jhiplu);
    expect(jokers.roleOf(card('7D')), JokerRole.alter);
    expect(jokers.roleOf(card('7S')), JokerRole.joker);
    expect(jokers.roleOf(card('8D')), isNull);
  });

  test('poplu and jhiplu wrap around the ace and the king', () {
    expect(Jokers(card('KS')).roleOf(card('AS')), JokerRole.poplu);
    expect(Jokers(card('AS')).roleOf(card('KS')), JokerRole.jhiplu);
    expect(Jokers(card('AS')).roleOf(card('AC')), JokerRole.alter);
  });
}

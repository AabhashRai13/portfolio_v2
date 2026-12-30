/** The games in the phone's Games folder, as lib/features/landing/domain/models/phone_game.dart lists them. */
export const games = [{ id: 'bunk', name: 'Bunk', route: '/game/bunk' }] as const;

export type GameId = (typeof games)[number]['id'];

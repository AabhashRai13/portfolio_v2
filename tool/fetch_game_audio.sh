#!/bin/sh
# Downloads the game's sounds, all of them CC0 recordings from Freesound, and
# cuts each one down to a short mono WAV. Needs curl, ffmpeg and bc. Run from
# anywhere:
#   tool/fetch_game_audio.sh
# assets/audio/neon_protocol/CREDITS.md says where each sound comes from.
set -eu

out=$(cd "$(dirname "$0")/.." && pwd)/assets/audio/neon_protocol
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
made=$work/made
mkdir "$made"
freesound=https://cdn.freesound.org/previews

# name to keep it under, Freesound's number for the sound and for its maker
fetch() {
  curl -fsSL -A "Mozilla/5.0" -o "$work/$1.mp3" \
    "$freesound/$(($2 / 1000))/$2_$3-hq.mp3"
}

# name, recording, second to start at, seconds to keep, seconds to die away
# over, peak in dB
cut() {
  ffmpeg -v error -y -ss "$3" -t "$4" -i "$work/$2.mp3" \
    -af "afade=t=in:d=0.004,areverse,afade=t=in:d=$5,areverse" \
    -ac 1 -ar 22050 "$work/cut.wav"
  write "$1" "$work/cut.wav" "$6"
}

# A cut that also comes in slowly, for what has no beginning of its own or
# is better without it:
# name, recording, second to start at, seconds to keep, seconds to come in
# over, seconds to die away over, peak in dB
swell() {
  ffmpeg -v error -y -ss "$3" -t "$4" -i "$work/$2.mp3" \
    -af "afade=t=in:d=$5,areverse,afade=t=in:d=$6,areverse" \
    -ac 1 -ar 22050 "$work/swell.wav"
  write "$1" "$work/swell.wav" "$7"
}

# Brings the loudest moment of a sound to the given peak.
write() {
  loudest=$(ffmpeg -v info -i "$2" -af volumedetect -f null - 2>&1 |
    sed -n 's/.*max_volume: \(.*\) dB/\1/p')
  gain=$(echo "$3 - ($loudest)" | bc -l)
  ffmpeg -v error -y -i "$2" -af "volume=${gain}dB" -ac 1 -ar 22050 \
    -c:a pcm_s16le -bitexact -map_metadata -1 "$made/$1.wav"
  echo "$1"
}

fetch sneakers 170506 1480854
fetch trainers 170501 1480854
fetch hard_shoes 50725 179538
fetch handle 104020 179538
fetch clothes 334219 4290188
fetch stick 352719 6513636
fetch football 378355 7020379
fetch catch 514989 10132653
fetch slap 321810 5501856
fetch keys 788310 12262933
fetch whistle 218318 1480854
fetch shout 345431 4038846
fetch bell 217486 4017029
fetch extinguisher 561328 12280480
fetch timpani 369394 5622625
fetch relief 618526 11526892
fetch slam 48980 120830
fetch birds 387964 1738686

cut own_step_1 sneakers 4.92 0.3 0.08 -6
cut own_step_2 sneakers 8.76 0.3 0.08 -6
cut own_step_3 sneakers 19.18 0.3 0.08 -6
cut rival_step_1 trainers 1.69 0.3 0.08 -6
cut rival_step_2 trainers 10.615 0.3 0.08 -6
cut rival_step_3 trainers 12.135 0.3 0.08 -6
cut staff_step_1 hard_shoes 6.88 0.36 0.1 -6
cut staff_step_2 hard_shoes 9.12 0.36 0.1 -6
cut staff_step_3 hard_shoes 14.095 0.36 0.1 -6
cut door handle 0.3 0.7 0.2 -6
cut hide clothes 0 0.5 0.15 -8
cut ball_throw stick 0.03 0.36 0.08 -8
cut ball_bounce_1 football 1.255 0.4 0.15 -6
cut ball_bounce_2 football 3.645 0.4 0.15 -6
cut ball_hit slap 0.08 0.3 0.1 -6
cut ball_taken catch 0 0.18 0.04 -8
cut item_taken keys 0.27 0.6 0.15 -8
cut whistle whistle 0.09 0.9 0.2 -9
cut shout shout 0.06 0.7 0.1 -8
cut alarm_bell bell 2.7 1.3 0.5 -9
cut spray extinguisher 0.22 1.0 0.3 -8
swell noticed timpani 0.04 0.9 0.15 0.5 -9
cut chased timpani 0 1.3 0.6 -6
cut all_clear relief 0.27 0.95 0.2 -8
cut caught slam 0.02 1.2 0.4 -6
swell escaped birds 4 2.2 0.4 0.9 -9

# Only a whole new set takes the place of the old one.
rm -f "$out"/*.wav
mv "$made"/*.wav "$out"

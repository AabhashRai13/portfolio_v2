#!/bin/sh
# Downloads the game's sounds, all of them CC0 recordings, and cuts each one
# down to a short mono WAV. Needs curl, unzip and ffmpeg. Run from anywhere:
#   tool/fetch_game_audio.sh
# assets/audio/neon_protocol/CREDITS.md says where each sound comes from.
set -eu

out=$(cd "$(dirname "$0")/.." && pwd)/assets/audio/neon_protocol
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
made=$work/made
mkdir "$made"
kenney_pack=https://opengameart.org/sites/default/files/RPGsounds_Kenney.zip
freesound=https://cdn.freesound.org/previews

fetch() {
  mkdir -p "$(dirname "$work/$2")"
  curl -fsSL -A "Mozilla/5.0" -o "$work/$2" "$1"
}

# name, source, seconds to keep, peak in dB
trim() {
  ffmpeg -v error -y -i "$work/$2" \
    -af "silenceremove=start_periods=1:start_threshold=-38dB,atrim=0:$3,afade=t=in:d=0.004,areverse,afade=t=in:d=0.04,areverse" \
    -ac 1 -ar 22050 "$work/trimmed.wav"
  write "$1" "$work/trimmed.wav" "$4"
}

# A trimmed sound played slower, which makes it deeper: name, sound, speed,
# seconds to keep, peak in dB
deepen() {
  ffmpeg -v error -y -i "$made/$2.wav" \
    -af "asetrate=22050*$3,aresample=22050,atrim=0:$4,afade=t=in:d=0.004,areverse,afade=t=in:d=0.06,areverse" \
    -ac 1 -ar 22050 "$work/deepened.wav"
  write "$1" "$work/deepened.wav" "$5"
}

# The footstep that everybody shares, played faster or slower so that the
# hunters can be told apart: name, sound, speed, peak in dB
pitch() {
  ffmpeg -v error -y -i "$made/$2.wav" \
    -af "asetrate=22050*$3,aresample=22050" -ac 1 -ar 22050 "$work/pitched.wav"
  write "$1" "$work/pitched.wav" "$4"
}

# Sounds that nobody recorded. A bell is two high notes that flutter, and a
# fire extinguisher is hiss that dies away: name, peak in dB
ring() {
  ffmpeg -v error -y -f lavfi -i "sine=f=2100:d=1.2" \
    -f lavfi -i "sine=f=2650:d=1.2" -filter_complex \
    "[0][1]amix=2,tremolo=f=28:d=0.9,afade=t=in:d=0.004,afade=t=out:st=1:d=0.2" \
    -ac 1 -ar 22050 "$work/ring.wav"
  write "$1" "$work/ring.wav" "$2"
}

hiss() {
  ffmpeg -v error -y -f lavfi -i "anoisesrc=color=white:d=1:seed=7" \
    -af "highpass=f=2500,afade=t=in:d=0.03,afade=t=out:st=0.4:d=0.6" \
    -ac 1 -ar 22050 "$work/hiss.wav"
  write "$1" "$work/hiss.wav" "$2"
}

# What tells the player how he stands: two soft notes going up when he is
# noticed, a sting when a chase begins and two notes coming down when he is in
# the clear: name, peak in dB
notice() {
  ffmpeg -v error -y -f lavfi -i "sine=f=660:d=0.12" \
    -f lavfi -i "sine=f=880:d=0.12" -filter_complex "
    [0]afade=t=in:d=0.01,afade=t=out:st=0.05:d=0.07[low];
    [1]afade=t=in:d=0.01,afade=t=out:st=0.05:d=0.07[high];
    [low][high]concat=n=2:v=0:a=1" -ac 1 -ar 22050 "$work/notice.wav"
  write "$1" "$work/notice.wav" "$2"
}

sting() {
  ffmpeg -v error -y -f lavfi -i \
    "aevalsrc='(sgn(sin(2*PI*220*t))+sgn(sin(2*PI*233*t)))/4*exp(-9*t)':s=22050:d=0.35" \
    -af "afade=t=in:d=0.002,afade=t=out:st=0.3:d=0.05" \
    -ac 1 -ar 22050 "$work/sting.wav"
  write "$1" "$work/sting.wav" "$2"
}

relax() {
  ffmpeg -v error -y -f lavfi -i "sine=f=880:d=0.18" \
    -f lavfi -i "sine=f=587:d=0.18" -filter_complex "
    [0]afade=t=in:d=0.02,afade=t=out:st=0.08:d=0.1[high];
    [1]afade=t=in:d=0.02,afade=t=out:st=0.06:d=0.12[low];
    [high][low]concat=n=2:v=0:a=1" -ac 1 -ar 22050 "$work/relax.wav"
  write "$1" "$work/relax.wav" "$2"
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

# A stretch of birdsong whose last second is blended into its first, so that
# it can go round and round without a join.
loop() {
  ffmpeg -v error -y -i "$work/$2" -filter_complex "
    [0:a]atrim=$3:$(($3 + 9)),asetpts=PTS-STARTPTS,aresample=22050,asplit=3[a][b][c];
    [a]atrim=8:9,asetpts=PTS-STARTPTS[tail];
    [b]atrim=0:1,asetpts=PTS-STARTPTS[head];
    [c]atrim=1:8,asetpts=PTS-STARTPTS[middle];
    [tail][head]acrossfade=d=1:c1=tri:c2=tri[join];
    [join][middle]concat=n=2:v=0:a=1" -ac 1 -ar 22050 "$work/loop.wav"
  write "$1" "$work/loop.wav" "$4"
}

fetch "$kenney_pack" kenney/pack.zip
unzip -q "$work/kenney/pack.zip" -d "$work/kenney"
fetch "$freesound/514/514640_11300839-hq.mp3" bounce/bounce.mp3
fetch "$freesound/153/153092_2364699-hq.mp3" locker/locker.mp3
fetch "$freesound/218/218318_1480854-hq.mp3" whistle/whistle.mp3
fetch "$freesound/345/345431_4038846-hq.mp3" shout/shout.mp3
fetch "$freesound/173/173958_2437358-hq.mp3" caught/caught.mp3
fetch "$freesound/448/448275_8282364-hq.mp3" escaped/escaped.mp3
fetch "$freesound/387/387964_1738686-hq.mp3" birds/birds.mp3

trim footstep kenney/OGG/footstep05.ogg 0.35 -7
pitch footstep_low footstep 0.78 -7
pitch footstep_stub footstep 1.12 -7
pitch footstep_slink footstep 1.25 -7
trim door kenney/OGG/doorOpen_1.ogg 1.0 -4
trim hide locker/locker.mp3 1.0 -4
trim ball_throw kenney/OGG/cloth1.ogg 0.4 -8
trim ball_bounce bounce/bounce.mp3 0.6 -4
deepen ball_hit ball_bounce 0.55 0.5 -4
trim ball_taken kenney/OGG/handleSmallLeather.ogg 0.4 -6
trim item_taken kenney/OGG/handleCoins.ogg 0.6 -5
trim whistle whistle/whistle.mp3 1.2 -4
trim shout shout/shout.mp3 0.9 -4
trim caught caught/caught.mp3 2.0 -4
trim escaped escaped/escaped.mp3 2.5 -5
loop ambience birds/birds.mp3 4 -12
ring alarm_bell -7
hiss spray -9
notice noticed -10
sting chased -8
relax all_clear -10

# Only a whole new set takes the place of the old one.
rm -f "$out"/*.wav
mv "$made"/*.wav "$out"

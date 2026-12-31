#!/usr/bin/env bash
# Uploads a release so the site works at every moment: new files first, then the
# pages that need them, then the server rules, then the home page, and old files
# go last.
#
#   tool/upload_release.sh <release folder> <remote folder>...
#
# Of several remote folders, the first that exists is used.
# FTP_SERVER, FTP_USERNAME and FTP_PASSWORD say where. KEEP_UNLISTED=1 leaves
# files the release does not have.
set -euo pipefail

release=${1:?release folder}
shift
remote=${1:?remote folder}
passes=${UPLOAD_PASSES:-3}
pause=${UPLOAD_PAUSE:-30}

[ -f "$release/deploy-manifest.json" ] || {
  echo "$release is not an assembled release." >&2
  exit 1
}

parts=$(mktemp -d)
trap 'rm -rf "$parts"' EXIT

# Left to itself lftp waits five minutes on a dead connection and tries a
# thousand times, which once hung a deploy for hours without a word. Hostinger
# also turns unencrypted FTP away, so encryption is forced, not just accepted.
on_server() {
  lftp -c "
    set ssl:verify-certificate no;
    set ftp:ssl-force yes;
    set ftp:ssl-protect-data yes;
    set ftp:ssl-protect-list yes;
    set ftp:list-options -a;
    set cmd:fail-exit yes;
    set net:timeout 60;
    set net:max-retries 3;
    set net:reconnect-interval-base 10;
    set xfer:clobber on;
    set mirror:exclude-regex '(^|/)\\.nfs';
    open -u ${FTP_USERNAME:-},${FTP_PASSWORD:-} $FTP_SERVER;
    $1
  "
}

# "Access failed" is how lftp says that a folder is missing. After any other
# answer, such as a refused login, the next folder could be the wrong one.
choose_remote() {
  local candidate answer
  for candidate in "$@"; do
    if answer=$(on_server "cd $candidate" 2>&1); then
      remote=$candidate
      return
    fi
    [[ $answer == *'Access failed'* ]] || {
      echo "The FTP server did not let us in: $answer" >&2
      exit 1
    }
  done
  echo "None of these folders is on the server: $*" >&2
  exit 1
}

# The home page waits for the rules, because older ones answer every address of
# the app with it.
part_of() {
  case "$1" in
    ./index.html) echo home ;;
    *.html | *.md | *.txt | *.xml) echo pages ;;
    *) echo files ;;
  esac
}

# The folders with a name of their own for every content. A release from before
# the phone and the games were split has the last one.
app_folders=(phone-app game-app app)

split_release() {
  local folder path part other=()
  mkdir "$parts/all"
  cp -R "$release/." "$parts/all/"

  mkdir "$parts/apps" "$parts/files" "$parts/pages" "$parts/rules" "$parts/home" "$parts/manifest"
  for folder in "${app_folders[@]}"; do
    other+=(! -path "./$folder/*")
    [ ! -d "$parts/all/$folder" ] || cp -Rp "$parts/all/$folder" "$parts/apps/"
  done
  cp -p "$parts/all/.htaccess" "$parts/rules/"
  cp -p "$parts/all/deploy-manifest.json" "$parts/manifest/"
  (cd "$parts/all" && find . -type f "${other[@]}" ! -path ./.htaccess ! -path ./deploy-manifest.json) |
    while read -r path; do
      part=$(part_of "$path")
      mkdir -p "$parts/$part/$(dirname "$path")"
      cp -p "$parts/all/$path" "$parts/$part/$path"
    done
}

# Hostinger refuses a file while the ".in." copy of a stalled upload of it lies
# around.
clear_partial_uploads() {
  local partial
  on_server "cd $remote; find" | { grep -E '(^|/)\.in\.' || true; } | { grep -v '^\./blog-media/' || true; } |
    while read -r partial; do
      on_server "cd $remote; rm -f \"$partial\""
    done
}

# --overwrite keeps the live copy of a file until its replacement has arrived.
send() {
  on_server "lcd $parts/$1; cd $remote; mirror -R --overwrite --verbose $3 ./ $2"
}

delete_unlisted() {
  [ -z "${KEEP_UNLISTED:-}" ] || return 0
  on_server "lcd $parts/all; cd $remote; mirror -R --delete --ignore-time --verbose --exclude ^blog-media/ ./ ./"
}

# Only app files, whose folder is named after its contents, may be skipped when
# the server has them. For the rest lftp would compare dates, and a server's
# clock cannot be trusted.
upload() {
  clear_partial_uploads &&
    send apps ./ --ignore-time &&
    send files ./ --transfer-all &&
    send pages ./ --transfer-all &&
    send rules ./ --transfer-all &&
    send home ./ --transfer-all &&
    send manifest ./ --transfer-all &&
    delete_unlisted
}

[ $# -eq 1 ] || choose_remote "$@"
split_release
for pass in $(seq 1 "$passes"); do
  echo "Upload pass $pass of $passes"
  if upload; then
    echo "Every file is on the server."
    exit 0
  fi
  echo "This pass did not finish."
  [ "$pass" = "$passes" ] || sleep "$pause"
done

echo "The upload is incomplete after $passes passes. The site still has the files its pages need; run the deploy again to finish." >&2
exit 1

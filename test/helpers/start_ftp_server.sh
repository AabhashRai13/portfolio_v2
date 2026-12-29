#!/usr/bin/env bash
# Starts ProFTPD for rehearsing an upload, set up as Hostinger's server behaves:
# encryption required, and each upload kept as ".in.<name>." until it is whole.
#
#   test/helpers/start_ftp_server.sh <folder> <port>
#
# The user is "site" with the password "rehearsal", and lands in <folder>/site.
set -euo pipefail

home=${1:?folder}
port=${2:?port}
mkdir -p "$home/site"
openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=localhost \
  -keyout "$home/key.pem" -out "$home/cert.pem" 2>/dev/null
echo "site:$(openssl passwd -6 rehearsal):$(id -u):$(id -g)::$home/site:/bin/false" >"$home/users"
chmod 600 "$home/users" "$home/key.pem"
modules=$(dirname "$(find /usr/lib -name mod_tls.so | head -1)")

# Some builds hold these parts already, others keep them in files.
load_modules() {
  local name
  for name in ls xfer tls; do
    [ ! -f "$modules/mod_$name.so" ] || echo "LoadModule mod_$name.c"
  done
}

cat >"$home/proftpd.conf" <<CONF
ModulePath $modules
$(load_modules)
ServerType standalone
ServerName rehearsal
DefaultServer on
Port $port
UseIPv6 off
User $(id -un)
Group $(id -gn)
PidFile $home/proftpd.pid
ScoreboardFile $home/scoreboard
SystemLog $home/server.log
<IfModule mod_delay.c>
  DelayEngine off
</IfModule>
AuthOrder mod_auth_file.c
AuthUserFile $home/users
RequireValidShell off
DefaultRoot ~
AllowOverwrite on
HiddenStores on
ListOptions "-a"
TLSEngine on
TLSRequired on
TLSOptions NoSessionReuseRequired
TLSRSACertificateFile $home/cert.pem
TLSRSACertificateKeyFile $home/key.pem
TLSLog $home/tls.log
CONF

# AppArmor would keep the server out of a folder that is not its usual one.
unconfined=()
! aa-enabled --quiet 2>/dev/null || unconfined=(aa-exec -p unconfined --)

sudo "${unconfined[@]}" proftpd -c "$home/proftpd.conf" || {
  [ ! -f "$home/server.log" ] || cat "$home/server.log" >&2
  exit 1
}

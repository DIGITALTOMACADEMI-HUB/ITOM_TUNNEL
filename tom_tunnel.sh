#!/bin/bash

set -o pipefail
clear
export DEBIAN_FRONTEND=noninteractive
source /etc/os-release
SUPPORT_LEVEL="unsupported"
case "$ID:$VERSION_ID" in
ubuntu:20.04) SUPPORT_LEVEL="legacy" ;;
ubuntu:22.04) SUPPORT_LEVEL="recommended" ;;
ubuntu:24.04) SUPPORT_LEVEL="supported" ;;
ubuntu:26.04) SUPPORT_LEVEL="supported" ;;
debian:11) SUPPORT_LEVEL="legacy" ;;
debian:12) SUPPORT_LEVEL="supported" ;;
*) SUPPORT_LEVEL="unsupported" ;;
esac
REINICIAR_AL_FINAL="no"
INICIO_INSTALACION=$(date +%s)
LOG_INSTALACION="/var/log/tomtunnel-instalacion.log"
CACHE_DESCARGAS="/tmp/tomtunnel-cache"
mkdir -p "$CACHE_DESCARGAS" >/dev/null 2>&1
: > "$LOG_INSTALACION" 2>/dev/null || LOG_INSTALACION="/dev/null"
XRAY_VER="v26.3.27"
HYSTERIA2_VER="app/v2.9.3"
SINGBOX_VER="1.12.22"
WEBMIN_VER="2.111"
mkdir -p /etc/dpkg/dpkg.cfg.d >/dev/null 2>&1
cat > /etc/dpkg/dpkg.cfg.d/01-tomtunnel-rapido <<'EOF_DPKG'
path-exclude=/usr/share/doc/*
path-include=/usr/share/doc/*/copyright
path-exclude=/usr/share/man/*
path-exclude=/usr/share/groff/*
path-exclude=/usr/share/info/*
EOF_DPKG
APT_OPC=(-y -o Dpkg::Use-Pty=0 -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)
RED='\033[38;5;203m'
GREEN='\033[38;5;84m'
YELLOW='\033[38;5;221m'
BLUE='\033[38;5;39m'
CYAN='\033[38;5;51m'
MAGENTA='\033[38;5;177m'
WHITE='\033[38;5;255m'
NC='\033[0m'
BOLD='\033[1m'
DIM='\033[2m'
GRIS='\033[38;5;245m'
GRIS2='\033[38;5;240m'
ACC='\033[38;5;44m'
ACC2='\033[38;5;81m'
ACC3='\033[38;5;117m'
VIOLETA='\033[38;5;141m'
ROSA='\033[38;5;212m'
NARANJA='\033[38;5;215m'
OKC='\033[38;5;84m'
BG_TITULO='\033[48;5;24m\033[97m\033[1m'
BG_FASE='\033[48;5;23m\033[38;5;122m\033[1m'
BG_OK='\033[48;5;22m\033[38;5;120m\033[1m'
BG_ERR='\033[48;5;52m\033[38;5;210m\033[1m'
ANCHO=64
LINEA_D="$(printf '━%.0s' $(seq 1 $ANCHO))"
LINEA_S="$(printf '─%.0s' $(seq 1 $ANCHO))"
LINEA_G="$(printf '━%.0s' $(seq 1 $((ANCHO + 2))))"
LOCALE_UTF8=0
case "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" in
*UTF-8*|*utf-8*|*UTF8*|*utf8*) LOCALE_UTF8=1 ;;
esac
if [ "$LOCALE_UTF8" -eq 0 ] && locale -a 2>/dev/null | grep -qi '^C\.utf-\?8$'; then
export LC_ALL=C.UTF-8
LOCALE_UTF8=1
fi
ui_plano() { printf '%b' "$1" | sed -e 's/\x1b\[[0-9;]*m//g'; }
ui_visible() {
local t; t="$(ui_plano "$1")"
if [ "$LOCALE_UTF8" -eq 1 ]; then
printf '%s' "${#t}"
else
printf '%s' "$(printf '%s' "$t" | LC_ALL=C tr -d '\200-\277' | LC_ALL=C wc -c | tr -d ' ')"
fi
}
ui_top() { printf "${ACC}┏%s┓${NC}\n" "$LINEA_D"; }
ui_sep() { printf "${ACC}┣%s┫${NC}\n" "$LINEA_S"; }
ui_bot() { printf "${ACC}┗%s┛${NC}\n" "$LINEA_D"; }
ui_fila() {
local txt="$1" vis relleno
vis=$(ui_visible "$txt")
relleno=$(( ANCHO - 2 - vis )); [ "$relleno" -lt 0 ] && relleno=0
printf "${ACC}║${NC} %b%*s ${ACC}║${NC}\n" "$txt" "$relleno" ""
}
ui_titulo() {
local txt="$1" vis izq der
vis=$(ui_visible "$txt")
izq=$(( (ANCHO - vis) / 2 )); [ "$izq" -lt 0 ] && izq=0
der=$(( ANCHO - vis - izq )); [ "$der" -lt 0 ] && der=0
printf "${ACC}║${NC}%*s%b%*s${ACC}║${NC}\n" "$izq" "" "$txt" "$der" ""
}
ui_ok()    { printf "     ${OKC}✓${NC} ${WHITE}%b${NC}\n" "$1"; }
ui_info()  { printf "     ${ACC3}ℹ${NC} ${GRIS}%b${NC}\n" "$1"; }
ui_aviso() { printf "     ${YELLOW}▲${NC} ${YELLOW}%b${NC}\n" "$1"; }
ui_error() { printf "     ${RED}✗${NC} ${RED}%b${NC}\n" "$1"; }
titulo_ascii() {
if command -v figlet >/dev/null 2>&1; then
if command -v lolcat >/dev/null 2>&1; then
figlet -c "$1" 2>/dev/null | lolcat 2>/dev/null && return 0
fi
figlet -c "$1" 2>/dev/null && return 0
fi
ui_top; ui_titulo "${WHITE}${BOLD}$1${NC}"; ui_bot
}
tiempo_transcurrido() {
local s=$(( $(date +%s) - INICIO_INSTALACION ))
printf '%02d:%02d' $((s / 60)) $((s % 60))
}
FASE_ACTUAL=0
FASE_TOTAL=20
CABECERA_MOSTRADA=0
ui_regla() { printf "${ACC}%s${NC}\n" "$LINEA_G"; }
cabecera_instalacion() {
[ "$CABECERA_MOSTRADA" -eq 1 ] && return 0
CABECERA_MOSTRADA=1
echo ""
ui_regla
printf "  ${BG_TITULO} INSTALLATION MENU ${NC}  ${ACC3}TOM_TUNNEL SCRIPT${NC}  ${GRIS2}·${NC}  ${VIOLETA}%s stages${NC}\n" "$FASE_TOTAL"
ui_regla
echo ""
}
fase() {
cabecera_instalacion
FASE_ACTUAL=$((FASE_ACTUAL + 1))
local nombre="$1" pct llenos i barra="" vis relleno
pct=$(( FASE_ACTUAL * 100 / FASE_TOTAL ))
llenos=$(( pct * 12 / 100 ))
for ((i = 0; i < 12; i++)); do
if [ "$i" -lt "$llenos" ]; then barra="${barra}▰"; else barra="${barra}▱"; fi
done
vis=$(ui_visible "$nombre"); relleno=$(( 38 - vis )); [ "$relleno" -lt 0 ] && relleno=0
printf "  ${ACC}●${NC} ${GRIS2}%02d${GRIS}/%02d${NC}  ${WHITE}${BOLD}%s${NC}%*s ${ACC2}%s${NC} ${ACC3}%3d%%${NC} ${GRIS2}%s${NC}\n" \
"$FASE_ACTUAL" "$FASE_TOTAL" "$nombre" "$relleno" "" "$barra" "$pct" "$(tiempo_transcurrido)"
}
MARCA_APT="$CACHE_DESCARGAS/.apt-actualizado"
actualizar_indices_apt() {
[ -f "$MARCA_APT" ] && return 0
apt-get update -y > /dev/null 2>&1
: > "$MARCA_APT" 2>/dev/null
return 0
}
ARQ_SISTEMA="$(uname -m)"
detectar_oracle_cloud() {
local marca=""
marca="$(cat /sys/class/dmi/id/chassis_asset_tag 2>/dev/null)"
[ "$marca" = "OracleCloud.com" ] && return 0
marca="$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null)"
case "$marca" in *Oracle*) return 0 ;; esac
marca="$(cat /sys/class/dmi/id/product_name 2>/dev/null)"
case "$marca" in *Oracle*|*OCI*|*Standard.E*|*Standard.A*|*Standard.VM*) return 0 ;; esac
return 1
}
abrir_firewall_oracle() {
detectar_oracle_cloud || return 0
ui_info "Oracle Cloud VPS detected: opening internal firewall ports..."
command -v iptables >/dev/null 2>&1 || return 0
iptables -P INPUT ACCEPT > /dev/null 2>&1
iptables -P FORWARD ACCEPT > /dev/null 2>&1
iptables -P OUTPUT ACCEPT > /dev/null 2>&1
iptables -F > /dev/null 2>&1
iptables -t nat -F > /dev/null 2>&1
if command -v ip6tables >/dev/null 2>&1; then
ip6tables -P INPUT ACCEPT > /dev/null 2>&1
ip6tables -P FORWARD ACCEPT > /dev/null 2>&1
ip6tables -P OUTPUT ACCEPT > /dev/null 2>&1
ip6tables -F > /dev/null 2>&1
fi
if command -v netfilter-persistent >/dev/null 2>&1; then
netfilter-persistent save > /dev/null 2>&1
else
mkdir -p /etc/iptables > /dev/null 2>&1
iptables-save > /etc/iptables/rules.v4 2>/dev/null
command -v ip6tables-save >/dev/null 2>&1 && ip6tables-save > /etc/iptables/rules.v6 2>/dev/null
fi
ui_ok "VM internal firewall opened (Oracle Cloud)."
ui_aviso "You must still open the ports in the OCI console Security List / NSG."
}
abrir_firewall_oracle
PIDS_DESCARGA=()
bajar_archivo() {
local url="$1" destino="$2"
if command -v curl >/dev/null 2>&1; then
curl -fsSL --connect-timeout 10 --max-time 600 --retry 2 --retry-delay 2 -o "$destino" "$url" 2>/dev/null
else
wget -q --timeout=20 --tries=3 -O "$destino" "$url" 2>/dev/null
fi
}
descargar_cache() {
local nombre="$1" url="$2" destino="$CACHE_DESCARGAS/$1"
[ -s "$destino" ] && return 0
if bajar_archivo "$url" "$destino.parcial" && [ -s "$destino.parcial" ]; then
mv -f "$destino.parcial" "$destino" 2>/dev/null
else
rm -f "$destino.parcial" 2>/dev/null
fi
return 0
}
usar_cache() {
local nombre="$1" destino="$2" url="$3" espera=0
while [ -e "$CACHE_DESCARGAS/$nombre.parcial" ] && [ "$espera" -lt 600 ]; do
sleep 1; espera=$((espera + 1))
done
if [ -s "$CACHE_DESCARGAS/$nombre" ]; then
cp -f "$CACHE_DESCARGAS/$nombre" "$destino" 2>/dev/null && return 0
fi
bajar_archivo "$url" "$destino"
}
iniciar_descargas_paralelas() {
command -v curl >/dev/null 2>&1 || command -v wget >/dev/null 2>&1 || return 0
local xray_zip hyst2_bin sb_suf udp_url zi_suf bad_bin h2v
h2v="${HYSTERIA2_VER//\//-}"
case "$ARQ_SISTEMA" in
x86_64|amd64)
xray_zip="Xray-linux-64.zip"; hyst2_bin="hysteria-linux-amd64"; sb_suf="amd64"; zi_suf="amd64"
udp_url="https://raw.githubusercontent.com/mahpud896/UDP-Custom/main/bin/udp-custom-linux-amd64" ;;
aarch64|arm64)
xray_zip="Xray-linux-arm64-v8a.zip"; hyst2_bin="hysteria-linux-arm64"; sb_suf="arm64"; zi_suf="arm64"
udp_url="https://raw.githubusercontent.com/powermx/udp-custom-arm64/main/udp-custom-linux-arm64" ;;
armv7l|armv7*|armv6l)
xray_zip="Xray-linux-arm32-v7a.zip"; hyst2_bin="hysteria-linux-arm"; sb_suf="armel"; zi_suf="arm"; udp_url="" ;;
i386|i486|i586|i686)
xray_zip="Xray-linux-32.zip"; hyst2_bin="hysteria-linux-386"; sb_suf=""; zi_suf=""; udp_url="" ;;
*)
xray_zip=""; hyst2_bin=""; sb_suf=""; zi_suf=""; udp_url="" ;;
esac
if [ "$(getconf LONG_BIT)" = "64" ]; then
bad_bin="https://www.dropbox.com/s/jo6qznzwbsf1xhi/badvpn-udpgw64"
else
bad_bin="https://www.dropbox.com/s/8gemt9c6k1fph26/badvpn-udpgw"
fi
if [ -n "$xray_zip" ]; then
descargar_cache "xray-${XRAY_VER}.zip" "https://github.com/XTLS/Xray-core/releases/download/${XRAY_VER}/${xray_zip}" &
PIDS_DESCARGA+=($!)
descargar_cache "xray-${XRAY_VER}.zip.dgst" "https://github.com/XTLS/Xray-core/releases/download/${XRAY_VER}/${xray_zip}.dgst" &
PIDS_DESCARGA+=($!)
fi
if [ -n "$hyst2_bin" ]; then
descargar_cache "hysteria2-${h2v}-${hyst2_bin}" "https://github.com/apernet/hysteria/releases/download/${HYSTERIA2_VER}/${hyst2_bin}" &
PIDS_DESCARGA+=($!)
descargar_cache "hysteria2-${h2v}-hashes.txt" "https://github.com/apernet/hysteria/releases/download/${HYSTERIA2_VER}/hashes.txt" &
PIDS_DESCARGA+=($!)
fi
if [ -n "$sb_suf" ]; then
descargar_cache "sing-box-${SINGBOX_VER}-${sb_suf}.deb" "https://github.com/SagerNet/sing-box/releases/download/v${SINGBOX_VER}/sing-box_${SINGBOX_VER}_linux_${sb_suf}.deb" &
PIDS_DESCARGA+=($!)
fi
if [ -n "$zi_suf" ]; then
descargar_cache "zivpn-1.4.9-${zi_suf}" "https://github.com/zahidbd2/udp-zivpn/releases/download/udp-zivpn_1.4.9/udp-zivpn-linux-${zi_suf}" &
PIDS_DESCARGA+=($!)
fi
if [ -n "$udp_url" ]; then
descargar_cache "udp-custom-${ARQ_SISTEMA}" "$udp_url" &
PIDS_DESCARGA+=($!)
fi
descargar_cache "webmin_${WEBMIN_VER}_all.deb" "https://github.com/webmin/webmin/releases/download/${WEBMIN_VER}/webmin_${WEBMIN_VER}_all.deb" &
PIDS_DESCARGA+=($!)
descargar_cache "sldns-server" "https://raw.githubusercontent.com/fisabiliyusri/SLDNS/main/slowdns/sldns-server" &
PIDS_DESCARGA+=($!)
descargar_cache "badvpn-udpgw" "$bad_bin" &
PIDS_DESCARGA+=($!)
descargar_cache "udp-custom-config.json" "https://raw.githubusercontent.com/mahpud896/UDP-Custom/main/config/config.json" &
PIDS_DESCARGA+=($!)
return 0
}
esperar_descargas() {
local pid
for pid in "${PIDS_DESCARGA[@]}"; do
kill -0 "$pid" 2>/dev/null && wait "$pid" 2>/dev/null
done
PIDS_DESCARGA=()
return 0
}
if ! command -v figlet >/dev/null 2>&1 || ! command -v lolcat >/dev/null 2>&1; then
apt-get install "${APT_OPC[@]}" -qq figlet lolcat > /dev/null 2>&1 \
|| apt-get install "${APT_OPC[@]}" -qq figlet > /dev/null 2>&1
fi
step() {
local msg="$1"; shift
local spin='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
local i=0 inicio fin dur status
inicio=$(date +%s)
tput civis 2>/dev/null
( "$@" ) >> "$LOG_INSTALACION" 2>&1 &
local pid=$!
printf "     ${GRIS2}│${NC} ${GRIS}%s${NC}" "$msg"
while kill -0 "$pid" 2>/dev/null; do
i=$(( (i + 1) % ${#spin} ))
printf "\r     ${ACC2}%s${NC} ${GRIS}%s${NC}\033[K" "${spin:$i:1}" "$msg"
sleep 0.1
done
wait "$pid"
status=$?
tput cnorm 2>/dev/null
fin=$(date +%s); dur=$(( fin - inicio ))
if [ $status -eq 0 ]; then
printf "\r     ${OKC}✓${NC} ${GRIS}%-50s${NC} ${GRIS2}%4ss${NC}\033[K\n" "$msg" "$dur"
else
printf "\r     ${RED}✗${NC} ${RED}%-50s${NC} ${RED}%4ss${NC}\033[K\n" "$msg" "$dur"
fi
return $status
}
mostrar_banner_instalador() {
clear
echo ""
ui_top
ui_titulo "${WHITE}${BOLD}H E X   A U T O   S C R I P T${NC}"
ui_titulo "${GRIS}installer  ·  by DIGITALTOMACADEMI${NC}"
ui_sep
ui_fila "${GRIS}Domain  ${NC} ${WHITE}${DOMAIN:-N/A}${NC}"
ui_fila "${GRIS}Sistema  ${NC} ${WHITE}${ID:-linux} ${VERSION_ID:-}${NC}   ${GRIS}soporte${NC} ${WHITE}${SUPPORT_LEVEL}${NC}"
ui_fila "${GRIS}Kernel   ${NC} ${WHITE}$(uname -r)${NC}   ${GRIS}arq${NC} ${WHITE}${ARQ_SISTEMA}${NC}"
ui_bot
echo ""
}
echo ""
ui_top
ui_titulo "${WHITE}${BOLD}INSTALADOR TOM_TUNNEL SCRIPT${NC}"
ui_titulo "${GRIS}SSH · Xray · Hysteria 1/2 · ZiVPN · UDP Custom · SlowDNS${NC}"
ui_sep
ui_fila "${WHITE}${BOLD}Sistemas operativos supporteds${NC}"
ui_fila ""
ui_fila "  ${OKC}✔${NC} ${WHITE}Debian 12${NC}       ${GRIS}recomendado${NC}"
ui_fila "  ${OKC}✔${NC} ${WHITE}Debian 11${NC}       ${GRIS}soporte legado${NC}"
ui_fila "  ${OKC}✔${NC} ${WHITE}Ubuntu 26.04${NC}    ${GRIS}supported${NC}"
ui_fila "  ${OKC}✔${NC} ${WHITE}Ubuntu 24.04${NC}    ${GRIS}supported${NC}"
ui_fila "  ${OKC}✔${NC} ${WHITE}Ubuntu 22.04${NC}    ${GRIS}recomendado${NC}"
ui_fila "  ${OKC}✔${NC} ${WHITE}Ubuntu 20.04${NC}    ${GRIS}soporte legado${NC}"
ui_sep
if [ "$SUPPORT_LEVEL" = "unsupported" ]; then
ui_fila "${RED}✗ Detected system: ${ID} ${VERSION_ID} (no supported)${NC}"
ui_bot
echo ""
ui_error "This installer only supports Ubuntu 20.04/22.04/24.04/26.04 and Debian 11/12."
exit 1
fi
ui_fila "${OKC}✔${NC} ${WHITE}Detected: ${ID} ${VERSION_ID}${NC} ${GRIS}(${SUPPORT_LEVEL})${NC}"
ui_bot
sleep 2
clear
ofus() {
unset txtofus
local str="$1" number=$(expr length "$1") c
for ((i=1; i<=number; i++)); do
c=$(echo "$str" | cut -b "$i")
case "$c" in
".") c="*";; "*") c=".";;
"1") c="@";; "@") c="1";;
"2") c="?";; "?") c="2";;
"4") c="%";; "%") c="4";;
"-") c="K";; "K") c="-";;
esac
txtofus+="$c"
done
echo "$txtofus" | rev
}

clear
ui_top
ui_titulo "${WHITE}${BOLD}DOMAIN CONFIGURATION${NC}"
ui_sep
ui_fila "${GRIS}Leave default to use server IP.${NC}"
ui_fila "${GRIS}With real domain a Let's Encrypt certificate is issued.${NC}"
ui_bot
echo ""
detectar_ip_publica() {
local ip=""
ip=$(curl -4 -s --max-time 5 https://ipv4.icanhazip.com 2>/dev/null | tr -d '[:space:]')
[ -z "$ip" ] && ip=$(curl -4 -s --max-time 5 https://api.ipify.org 2>/dev/null | tr -d '[:space:]')
[ -z "$ip" ] && ip=$(wget -qO- -T 5 -t 1 https://ipinfo.io/ip 2>/dev/null | tr -d '[:space:]')
[ -z "$ip" ] && ip=$(hostname -I 2>/dev/null | awk '{print $1}')
printf '%s' "$ip"
}
normalizar_dominio() {
local d="$1"
d="$(printf '%s' "$d" | tr -d '[:space:]' | tr 'A-Z' 'a-z')"
d="${d#http://}"
d="${d#https://}"
d="${d#*@}"
d="${d%%/*}"
d="${d%%:*}"
d="${d%.}"
printf '%s' "$d"
}
es_ipv4() { [[ "$1" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; }
es_fqdn() { [[ "$1" =~ ^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?(\.[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?)+$ ]]; }
SERVER_IP="$(detectar_ip_publica)"
if [ -t 0 ]; then
ENTRADA_TTY="/dev/stdin"
elif [ -r /dev/tty ]; then
ENTRADA_TTY="/dev/tty"
else
ENTRADA_TTY=""
fi
if [ -n "$ENTRADA_TTY" ]; then
while :; do
read -r -e -i "$SERVER_IP" -p "$(echo -e "  ${YELLOW}Xray domain${NC} ${GRIS}»${NC} ")" DOMAIN < "$ENTRADA_TTY"
DOMAIN="$(normalizar_dominio "${DOMAIN:-$SERVER_IP}")"
if es_ipv4 "$DOMAIN" || es_fqdn "$DOMAIN"; then
break
fi
ui_error "Invalid value. Enter a domain (example.com) or an IPv4 address."
done
else
DOMAIN="$(normalizar_dominio "${DOMAIN:-$SERVER_IP}")"
ui_info "No interactive terminal detected; using ${WHITE}${DOMAIN}${NC}"
fi
if [ -z "$DOMAIN" ]; then
ui_error "Could not determine the domain or the server public IP address."
exit 1
fi
export DOMAIN
echo ""
preparar_dns_certbot() {
actualizar_indices_apt
local faltantes=()
command -v dig     >/dev/null 2>&1 || faltantes+=(dnsutils)
command -v certbot >/dev/null 2>&1 || faltantes+=(certbot)
command -v curl    >/dev/null 2>&1 || faltantes+=(curl)
command -v wget    >/dev/null 2>&1 || faltantes+=(wget)
command -v openssl >/dev/null 2>&1 || faltantes+=(openssl)
[ "${#faltantes[@]}" -gt 0 ] && apt-get install "${APT_OPC[@]}" -qq "${faltantes[@]}" > /dev/null 2>&1
return 0
}
# Services that were active before the HTTP-01 challenge are restored afterwards.
TOM_STOPPED_80_UNITS=()
tom_stop_80_unit() {
  local unit="$1"
  [ -n "$unit" ] || return 0
  # Only stop an exact systemd service that is currently active.
  if systemctl is-active --quiet "$unit" 2>/dev/null; then
    systemctl stop "$unit" >/dev/null 2>&1 || return 1
    TOM_STOPPED_80_UNITS+=("$unit")
  fi
  return 0
}
tom_port_80_listeners() {
  command -v ss >/dev/null 2>&1 || return 2
  ss -H -lntp 'sport = :80' 2>/dev/null
}
tom_service_from_pid() {
  local pid="$1" cgroup unit status first_line
  # Prefer the process cgroup: it identifies custom units such as python-web.service.
  cgroup="$(cat "/proc/$pid/cgroup" 2>/dev/null || true)"
  unit="$(printf '%s\n' "$cgroup" | grep -oE '[^/]+\.service' | tail -n 1)"
  if [ -n "$unit" ]; then
    printf '%s' "$unit"
    return 0
  fi
  # Fallback for systemd versions that can map a PID to its owning unit.
  status="$(systemctl status "$pid" --no-pager --full 2>/dev/null || true)"
  first_line="$(printf '%s\n' "$status" | head -n 1)"
  unit="$(printf '%s\n' "$first_line" | grep -oE '[A-Za-z0-9_.@:-]+\.service' | head -n 1)"
  [ -n "$unit" ] && printf '%s' "$unit"
}
liberar_puerto_80() {
  local unit pid cmdline unresolved=0
  TOM_STOPPED_80_UNITS=()

  # Stop common web/proxy services only if they were active before this step.
  for unit in haproxy nginx xray sslh apache2 apache httpd lighttpd caddy openresty lsws h2o; do
    tom_stop_80_unit "$unit"
  done
  while IFS= read -r unit; do
    [ -n "$unit" ] && tom_stop_80_unit "$unit"
  done < <(systemctl list-units --no-legend --state=running 'ws-proxy@*.service' 2>/dev/null | awk '{print $1}')

  sleep 1
  if ! command -v ss >/dev/null 2>&1; then
    ui_error "The 'ss' command is unavailable; cannot verify TCP port 80."
    return 1
  fi

  # Resolve every remaining listener PID to its exact systemd unit.
  while IFS= read -r pid; do
    [ -n "$pid" ] || continue
    unit="$(tom_service_from_pid "$pid")"
    if [ -n "$unit" ]; then
      if ! tom_stop_80_unit "$unit"; then
        ui_aviso "Could not stop the service owning port 80: $unit"
      fi
    else
      unresolved=1
      cmdline="$(tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null || true)"
      ui_error "Port 80 listener PID $pid is not managed by a detected systemd service."
      ui_info "Executable: $(readlink -f "/proc/$pid/exe" 2>/dev/null || echo unknown)"
      ui_info "Command: ${cmdline:-unavailable}"
      ui_info "Review this process before stopping it; TOM_TUNNEL will not kill an unidentified process."
    fi
  done < <(tom_port_80_listeners | grep -oE 'pid=[0-9]+' | cut -d= -f2 | sort -u)

  sleep 1
  if tom_port_80_listeners | grep -q .; then
    ui_error "TCP port 80 is still occupied. Current listener details:"
    tom_port_80_listeners | while IFS= read -r line; do ui_error "$line"; done
    [ "$unresolved" -eq 1 ] && ui_info "Stop the identified application safely, then run the installer again."
    return 1
  fi

  ui_ok "TCP port 80 is available for the Let's Encrypt challenge."
  return 0
}
restaurar_servicios_80() {
  local unit
  for unit in "${TOM_STOPPED_80_UNITS[@]}"; do
    systemctl start "$unit" >/dev/null 2>&1 || ui_aviso "Could not restart previously active service: $unit"
  done
  TOM_STOPPED_80_UNITS=()
}
ips_del_dominio() { dig +short A "$1" @1.1.1.1 2>/dev/null | grep -E '^([0-9]{1,3}\.){3}[0-9]{1,3}$'; }
par_cert_coincide() {
local c="$1" k="$2" a b
a=$(openssl x509 -noout -pubkey -in "$c" 2>/dev/null)
b=$(openssl pkey -pubout -in "$k" 2>/dev/null)
[ -n "$a" ] && [ "$a" = "$b" ]
}
fase "SSL certificates and DNS tools"
iniciar_descargas_paralelas
step "Preparing DNS/SSL tools..." preparar_dns_certbot
iniciar_descargas_paralelas
mkdir -p /etc/xray > /dev/null 2>&1
if es_ipv4 "$DOMAIN"; then
USE_LETSENCRYPT=false
ui_info "Self-signed certificate for IP ${WHITE}$DOMAIN${NC}"
ui_aviso "Clients must enable 'allowInsecure' in TLS settings for port 443."
else
USE_LETSENCRYPT=true
ui_info "Checking that ${WHITE}$DOMAIN${NC}${GRIS} resolves to the server IP address...${NC}"
[ -z "$SERVER_IP" ] && SERVER_IP="$(detectar_ip_publica)"
DOMAIN_IPS="$(ips_del_dominio "$DOMAIN")"
if [ -z "$DOMAIN_IPS" ]; then
ui_error "Domain $DOMAIN does not resolve to any IP address (missing A record)."
ui_error "Create the A record and run the script again."
exit 1
fi
if ! printf '%s\n' "$DOMAIN_IPS" | grep -qx "$SERVER_IP"; then
ui_error "Domain $DOMAIN points to: $(printf '%s ' $DOMAIN_IPS)"
ui_error "This server IP address is $SERVER_IP."
ui_aviso "If you use Cloudflare, set the record to 'DNS only' (grey cloud) and try again."
exit 1
fi
ui_ok "Domain verified."
if ! liberar_puerto_80; then
ui_error "Port 80 is still in use; certbot --standalone cannot validate the domain."
ui_error "Check with: ss -lntp | grep ':80'"
restaurar_servicios_80
exit 1
fi
solicitar_certificado_le() {
certbot certonly --standalone --preferred-challenges http --non-interactive --agree-tos \
--keep-until-expiring --cert-name "$DOMAIN" -d "$DOMAIN" --email "admin@$DOMAIN" >> "$LOG_INSTALACION" 2>&1 && return 0
certbot certonly --standalone --preferred-challenges http --non-interactive --agree-tos \
--keep-until-expiring --cert-name "$DOMAIN" -d "$DOMAIN" --register-unsafely-without-email >> "$LOG_INSTALACION" 2>&1
}
if ! step "Requesting SSL certificate (Let's Encrypt)..." solicitar_certificado_le; then
ui_error "Could not issue the Let's Encrypt certificate for $DOMAIN."
ui_error "Details: $LOG_INSTALACION and /var/log/letsencrypt/letsencrypt.log"
restaurar_servicios_80
exit 1
fi
restaurar_servicios_80
CERT_PATH="/etc/letsencrypt/live/$DOMAIN/fullchain.pem"
KEY_PATH="/etc/letsencrypt/live/$DOMAIN/privkey.pem"
if [ ! -s "$CERT_PATH" ] || [ ! -s "$KEY_PATH" ]; then
ui_error "Certbot finished but the file does not exist: $CERT_PATH"
ui_error "Check: certbot certificates"
restaurar_servicios_80
exit 1
fi
echo "letsencrypt" > /etc/xray/cert_type
fi
if [ "$USE_LETSENCRYPT" = false ]; then
generar_cert_autofirmado() {
openssl req -x509 -nodes -days 3650 -newkey rsa:2048 \
-keyout /etc/xray/xray.key \
-out /etc/xray/xray.crt \
-subj "/CN=${DOMAIN}/O=TOM_TUNNEL/C=US" > /dev/null 2>&1
}
step "Generando certificado autofirmado..." generar_cert_autofirmado
echo "selfsigned" > /etc/xray/cert_type
else
cp -L "$CERT_PATH" /etc/xray/xray.crt 2>> "$LOG_INSTALACION"
cp -L "$KEY_PATH" /etc/xray/xray.key 2>> "$LOG_INSTALACION"
fi
if [ ! -s /etc/xray/xray.crt ] || [ ! -s /etc/xray/xray.key ]; then
ui_error "No valid certificate/key pair was created in /etc/xray/."
exit 1
fi
if ! par_cert_coincide /etc/xray/xray.crt /etc/xray/xray.key; then
ui_error "The Xray certificate and private key do not match."
exit 1
fi
chmod 644 /etc/xray/xray.crt > /dev/null 2>&1
chmod 600 /etc/xray/xray.key > /dev/null 2>&1
mkdir -p /etc/stunnel > /dev/null 2>&1
cat /etc/xray/xray.key /etc/xray/xray.crt > /etc/stunnel/stunnel.pem 2>/dev/null
chmod 600 /etc/stunnel/stunnel.pem > /dev/null 2>&1
chown root:root /etc/stunnel/stunnel.pem > /dev/null 2>&1
SSH_Port1='22'
SSH_Port2='299'
Stunnel_Port='127.0.0.1:4443'
Stunnel_Port_Num='4443'
Squid_Port1='3128'
Squid_Port2='8000'
WsPorts=('10080' '25' '2082' '2086')
WsPort='10080'
MainPort='666'
BHTTP_PORT1='8180'
HCR_PORT1='8780'
echo ""
ui_top
ui_titulo "${WHITE}${BOLD}SLOWDNS CONFIGURATION${NC}"
ui_sep
ui_fila "${GRIS}Nameserver (NS) pointing to this server. Press Enter to use the default.${NC}"
ui_bot
echo ""
read -p "$(echo -e "  ${YELLOW}Nameserver SlowDNS${NC} ${GRIS}»${NC} ")" -e -i "ns.tomtunnel.app" Nameserver
echo ""
Serverkey='819d82813183e4be3ca1ad74387e47c0c993b81c601b2d1473a3f47731c404ae'
Serverpub='7fbd1f8aa0abfe15a7903e837f78aba39cf61d36f183bd604daa2fe4ef3b7b59'
UDP_PORT=":36712"
HYST2_PORT="36713"
UDP_CUSTOM_PORT="36717"
ZIVPN_PORT="5667"
_default_obfs='TOM_TUNNEL'
_default_password='TOM_TUNNEL'
ui_top
ui_titulo "${WHITE}${BOLD}UDP / HYSTERIA CONFIGURATION${NC}"
ui_sep
ui_fila "${GRIS}Obfuscation and password used by Hysteria 1/2 and ZiVPN.${NC}"
ui_bot
echo ""
if [ -t 0 ]; then
read -e -p "$(echo -e "  ${YELLOW}Obfuscation (obfs)${NC} ${GRIS}»${NC} ")" -i "${_default_obfs}" _input_obfs
OBFS="${_input_obfs:-${_default_obfs}}"
read -e -p "$(echo -e "  ${YELLOW}UDP password${NC} ${GRIS}»${NC} ")" -i "${_default_password}" _input_pass
PASSWORD="${_input_pass:-${_default_password}}"
else
OBFS="${OBFS:-${_default_obfs}}"
PASSWORD="${PASSWORD:-${_default_password}}"
fi
echo ""
export OBFS PASSWORD
clear
sleep 1.5
Nginx_Port='85'
Dns_1='1.1.1.1'
Dns_2='1.0.0.1'
MyVPS_Time='Africa/Accra'
My_Chat_ID='344472672'
My_Bot_Key='8715170470:AAE8urT5fSWdZ_xgkwwZivN4kgHW9nBVxgY'
function ip_address(){
local IP="$( ip addr | egrep -o '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}' | egrep -v "^192\.168|^172\.1[6-9]\.|^172\.2[0-9]\.|^172\.3[0-2]\.|^10\.|^127\.|^255\.|^0\." | head -n 1 )"
[ -z "${IP}" ] && IP="$( wget -qO- -t1 -T2 ipv4.icanhazip.com 2>/dev/null )"
[ -z "${IP}" ] && IP="$( wget -qO- -t1 -T2 ipinfo.io/ip 2>/dev/null )"
[ ! -z "${IP}" ] && echo "${IP}" || echo
}
IPADDR="$(ip_address)"
mostrar_banner_instalador
fase "Updating system package indexes"
actualizar_sistema() {
actualizar_indices_apt
}
step "Actualizando (Apt Update)..." actualizar_sistema
systemctl stop systemd-resolved 2>/dev/null
systemctl disable systemd-resolved 2>/dev/null
SSH_SERVICE="ssh"; STUNNEL_SERVICE="stunnel4"; SQUID_SERVICE="squid"; SSLH_SERVICE="sslh"; NGINX_SERVICE="nginx"; SFTP_SUBSYSTEM="internal-sftp"
mkdir -p /etc/stunnel /etc/nginx/conf.d /etc/tomtunnel /var/run/sslh /etc/xray > /dev/null 2>&1
echo "$DOMAIN" > /etc/tomtunnel/domain.txt
ssh-keygen -A >/dev/null 2>&1 || true
echo iptables-persistent iptables-persistent/autosave_v4 boolean true | debconf-set-selections > /dev/null 2>&1
echo iptables-persistent iptables-persistent/autosave_v6 boolean true | debconf-set-selections > /dev/null 2>&1
HERRAMIENTAS_BASE=()
command -v ss >/dev/null 2>&1 || HERRAMIENTAS_BASE+=(iproute2)
command -v netfilter-persistent >/dev/null 2>&1 || HERRAMIENTAS_BASE+=(netfilter-persistent iptables-persistent)
command -v jq >/dev/null 2>&1 || HERRAMIENTAS_BASE+=(jq)
command -v curl >/dev/null 2>&1 || HERRAMIENTAS_BASE+=(curl)
instalar_herramientas_base() { apt-get install "${APT_OPC[@]}" -qq "${HERRAMIENTAS_BASE[@]}" > /dev/null 2>&1; }
if [ "${#HERRAMIENTAS_BASE[@]}" -gt 0 ]; then
step "Instalando herramientas base (${#HERRAMIENTAS_BASE[@]})" instalar_herramientas_base
fi
if ! systemctl list-unit-files | grep -q "^${STUNNEL_SERVICE}\.service"; then
if systemctl list-unit-files | grep -q "^stunnel\.service"; then STUNNEL_SERVICE="stunnel"; fi
fi
if ! systemctl list-unit-files | grep -q "^${SQUID_SERVICE}\.service"; then
if systemctl list-unit-files | grep -q "^squid3\.service"; then SQUID_SERVICE="squid3"; fi
fi
PACKAGE_LIST=(
neofetch sslh dnsutils stunnel4 squid nano sudo wget unzip tar zip gzip
iptables iptables-persistent netfilter-persistent bc cron dos2unix whois screen ruby
apt-transport-https software-properties-common gnupg2 ca-certificates curl net-tools
nginx haproxy certbot jq figlet git gcc make build-essential perl expect libdbi-perl vnstat socat
libnet-ssleay-perl libauthen-pam-perl libio-pty-perl apt-show-versions openssh-server rsyslog lsof procps
python3
)
AVAILABLE_PACKAGES=()
UNAVAILABLE_PACKAGES=()
PAQUETES_EN_REPO=" $(apt-cache show "${PACKAGE_LIST[@]}" 2>/dev/null | awk '/^Package: /{print $2}' | sort -u | tr '\n' ' ') "
if [[ "${#PAQUETES_EN_REPO}" -lt 5 ]]; then
for pkg in "${PACKAGE_LIST[@]}"; do
if apt-cache show "$pkg" >/dev/null 2>&1; then
AVAILABLE_PACKAGES+=("$pkg")
else
UNAVAILABLE_PACKAGES+=("$pkg")
fi
done
else
for pkg in "${PACKAGE_LIST[@]}"; do
if [[ "$PAQUETES_EN_REPO" == *" $pkg "* ]]; then
AVAILABLE_PACKAGES+=("$pkg")
else
UNAVAILABLE_PACKAGES+=("$pkg")
fi
done
fi
if [[ ${#UNAVAILABLE_PACKAGES[@]} -gt 0 ]]; then
ui_aviso "${YELLOW}Unavailable in this repository (skipped): ${UNAVAILABLE_PACKAGES[*]}${NC}"
fi
SSH_CLIENT_IP="$(echo "${SSH_CONNECTION:-}" | awk '{print $1}')"
if [[ "$SSH_CLIENT_IP" == *:* ]]; then
echo -e "${CYAN}Your current SSH session uses IPv6 ($SSH_CLIENT_IP); IPv6 will not be disabled to avoid disconnecting you.${NC}"
else
echo 1 > /proc/sys/net/ipv6/conf/all/disable_ipv6 2>/dev/null
sysctl -w net.ipv6.conf.all.disable_ipv6=1 > /dev/null 2>&1 && sysctl -w net.ipv6.conf.default.disable_ipv6=1 > /dev/null 2>&1
fi
rm -f /etc/resolv.conf > /dev/null 2>&1
printf 'nameserver %s\nnameserver %s\n' "$Dns_1" "$Dns_2" > /etc/resolv.conf
ln -fs /usr/share/zoneinfo/$MyVPS_Time /etc/localtime > /dev/null 2>&1
cat > /root/.profile <<'EOF_PROFILE'
clear
printf '\033[38;5;44m╔═════════════════════════════════════╗\033[0m\n'
printf '\033[38;5;44m║\033[0m   \033[1;38;5;255mH E X   A U T O   S C R I P T\033[0m    \033[38;5;44m║\033[0m\n'
printf '\033[38;5;44m║\033[0m   \033[38;5;141mpor DIGITALTOMACADEMI\033[0m                   \033[38;5;44m║\033[0m\n'
printf '\033[38;5;44m╚═════════════════════════════════════╝\033[0m\n'
printf '  \033[38;5;245mType\033[0m \033[1;38;5;221mmenu\033[0m \033[38;5;245mto open the panel.\033[0m\n\n'
EOF_PROFILE
echo iptables-persistent iptables-persistent/autosave_v4 boolean true | debconf-set-selections > /dev/null 2>&1
echo iptables-persistent iptables-persistent/autosave_v6 boolean true | debconf-set-selections > /dev/null 2>&1
fase "Installing system packages"
FAILED_PACKAGES=()
instalar_paquetes_bloque() {
apt-get install "${APT_OPC[@]}" -qq --no-install-suggests "${AVAILABLE_PACKAGES[@]}" > /dev/null 2>&1
}
if ! step "Installing ${#AVAILABLE_PACKAGES[@]} packages (single batch)" instalar_paquetes_bloque; then
ui_aviso "Batch installation failed; retrying packages individually to identify the failing package."
for pkg in "${AVAILABLE_PACKAGES[@]}"; do
if ! step "Instalando: ${pkg}" apt-get install "${APT_OPC[@]}" -qq "$pkg"; then
FAILED_PACKAGES+=("$pkg")
fi
done
fi
if [[ ${#FAILED_PACKAGES[@]} -gt 0 ]]; then
ui_error "${RED}Could not install: ${FAILED_PACKAGES[*]}${NC}"
fi
iniciar_descargas_paralelas
systemctl enable "$SSH_SERVICE" >/dev/null 2>&1 || true
systemctl enable rsyslog >/dev/null 2>&1 || true
systemctl restart rsyslog >/dev/null 2>&1 || true
command -v lolcat >/dev/null 2>&1 || gem install lolcat >/dev/null 2>&1
apt -y --purge remove apache2 ufw firewalld >/dev/null 2>&1
systemctl stop nginx > /dev/null 2>&1
fase "Webmin panel and base services"
instalar_webmin() {
local deb="/tmp/webmin_${WEBMIN_VER}_all.deb"
usar_cache "webmin_${WEBMIN_VER}_all.deb" "$deb" \
"https://github.com/webmin/webmin/releases/download/${WEBMIN_VER}/webmin_${WEBMIN_VER}_all.deb" || return 1
[ -s "$deb" ] || return 1
dpkg --install "$deb" > /dev/null 2>&1 || apt-get install -f "${APT_OPC[@]}" >/dev/null 2>&1
rm -f "$deb" >/dev/null 2>&1
return 0
}
step "Instalando panel Webmin" instalar_webmin
sed -i 's|ssl=1|ssl=0|g' /etc/webmin/miniserv.conf > /dev/null 2>&1
systemctl restart webmin >/dev/null 2>&1 || true
cat <<'tomtunnel77' > /etc/zorro-luffy
<br><font color="#C12267">TOM TUNNEL | VPN | SERVICE<br></font><br>
<font color="#b3b300"> x No DDOS<br></font>
<font color="#00cc00"> x No Torrent<br></font>
<font color="#ff1aff"> x No Spamming<br></font>
<font color="blue"> x No Phishing<br></font>
<font color="#A810FF"> x No Hacking<br></font><br>
<font color="red">• BROUGHT TO YOU BY <br></font><font color="#00cccc">https://t.me/RequestLab_X_Canal !<br></font>
tomtunnel77
fase "OpenSSH, SSLH y Stunnel"
rm -f /etc/ssh/sshd_config > /dev/null 2>&1
cat <<'MySSHConfig' > /etc/ssh/sshd_config
Port myPORT1
Port myPORT2
AddressFamily inet
ListenAddress 0.0.0.0
HostKey /etc/ssh/ssh_host_rsa_key
HostKey /etc/ssh/ssh_host_ecdsa_key
HostKey /etc/ssh/ssh_host_ed25519_key
PermitRootLogin yes
MaxSessions 5000
MaxStartups 500:30:1000
LoginGraceTime 30
PubkeyAuthentication yes
PasswordAuthentication yes
PermitEmptyPasswords no
UsePAM yes
X11Forwarding yes
PrintMotd no
ClientAliveInterval 120
ClientAliveCountMax 3
UseDNS no
Banner /etc/zorro-luffy
LogLevel QUIET
AcceptEnv LANG LC_*
Subsystem sftp SFTP_SUBSYSTEM
MySSHConfig
sed -i "s|myPORT1|$SSH_Port1|g" /etc/ssh/sshd_config > /dev/null 2>&1
sed -i "s|myPORT2|$SSH_Port2|g" /etc/ssh/sshd_config > /dev/null 2>&1
sed -i "s|SFTP_SUBSYSTEM|$SFTP_SUBSYSTEM|g" /etc/ssh/sshd_config > /dev/null 2>&1
sed -i -E '/password\s+(requisite|required)\s+pam_(cracklib|pwquality)\.so.*/d' /etc/pam.d/common-password > /dev/null 2>&1
sed -i 's/use_authtok //g' /etc/pam.d/common-password > /dev/null 2>&1
sed -i '/\/bin\/false/d' /etc/shells > /dev/null 2>&1
sed -i '/\/usr\/sbin\/nologin/d' /etc/shells > /dev/null 2>&1
echo '/bin/false' >> /etc/shells; echo '/usr/sbin/nologin' >> /etc/shells
systemctl restart "$SSH_SERVICE" > /dev/null 2>&1
cd /etc/default/ > /dev/null 2>&1
cat << sslh > /etc/default/sslh
RUN=yes
DAEMON=/usr/sbin/sslh
DAEMON_OPTS="--user sslh --listen 127.0.0.1:$MainPort --ssh 127.0.0.1:$SSH_Port1 --http 127.0.0.1:$WsPort --pidfile /var/run/sslh/sslh.pid"
sslh
cat > /etc/tmpfiles.d/sslh.conf <<'EOF_TMPFILES_SSLH'
d /run/sslh 0755 sslh sslh -
EOF_TMPFILES_SSLH
systemd-tmpfiles --create /etc/tmpfiles.d/sslh.conf > /dev/null 2>&1
systemctl daemon-reload > /dev/null 2>&1; systemctl enable "$SSLH_SERVICE" > /dev/null 2>&1; systemctl restart "$SSLH_SERVICE" > /dev/null 2>&1
cd > /dev/null 2>&1
StunnelDir=$(ls /etc/default | grep stunnel | head -n1)
cat <<'MyStunnelD' > /etc/default/$StunnelDir
ENABLED=1
FILES="/etc/stunnel/*.conf"
OPTIONS=""
BANNER="/etc/zorro-luffy"
PPP_RESTART=0
RLIMITS=""
MyStunnelD
cat <<'MyStunnelC' > /etc/stunnel/stunnel.conf
pid = /var/run/stunnel.pid
cert = /etc/stunnel/stunnel.pem
client = no
syslog = no
debug = 0
output = /dev/null
socket = l:TCP_NODELAY=1
socket = r:TCP_NODELAY=1
TIMEOUTclose = 0
[sslh]
accept = Stunnel_Port
connect = 127.0.0.1:MainPort
MyStunnelC
sed -i "s|Stunnel_Port|$Stunnel_Port|g" /etc/stunnel/stunnel.conf > /dev/null 2>&1
sed -i "s|MainPort|$MainPort|g" /etc/stunnel/stunnel.conf > /dev/null 2>&1
systemctl enable "$STUNNEL_SERVICE" > /dev/null 2>&1; systemctl restart "$STUNNEL_SERVICE" > /dev/null 2>&1
fase "Proxy WebSocket (Node.js)"
loc=/etc/socksproxy; mkdir -p $loc > /dev/null 2>&1; apt-get install "${APT_OPC[@]}" -qq nodejs > /dev/null 2>&1
cat <<EOF > $loc/proxy.js
const net = require('net');
process.on('uncaughtException', (err) => { console.error('Unhandled Exception:', err); });
const TARGET_HOST = '127.0.0.1'; const TARGET_PORT = $SSH_Port1;
const LISTEN_PORT = parseInt(process.argv[2]);
if (!LISTEN_PORT) { process.exit(1); }
const handleConnection = (clientSocket) => {
clientSocket.once('data', (data) => {
const targetSocket = net.connect(TARGET_PORT, TARGET_HOST, () => {
clientSocket.write('HTTP/1.1 101 <font color="yellow">TOM Tunnel</font>\r\n\r\n');
clientSocket.pipe(targetSocket); targetSocket.pipe(clientSocket);
});
targetSocket.on('error', () => clientSocket.destroy());
targetSocket.on('close', () => clientSocket.destroy());
});
clientSocket.on('error', () => {}); clientSocket.on('close', () => {});
};
const server = net.createServer(handleConnection);
server.listen(LISTEN_PORT, '0.0.0.0', () => { console.log(\`WS Proxy active on isolated port \${LISTEN_PORT}\`); });
EOF
cat <<'service' > /etc/systemd/system/ws-proxy@.service
[Unit]
Description=Node.js WebSocket Proxy on port %i
After=network.target nss-lookup.target
[Service]
Type=simple
User=root
WorkingDirectory=/etc/socksproxy
CapabilityBoundingSet=CAP_NET_ADMIN CAP_NET_BIND_SERVICE
AmbientCapabilities=CAP_NET_ADMIN CAP_NET_BIND_SERVICE
NoNewPrivileges=true
LimitNOFILE=1048576
Restart=always
RestartSec=1
ExecStart=/usr/bin/node /etc/socksproxy/proxy.js %i
SyslogIdentifier=ws-proxy-%i
[Install]
WantedBy=multi-user.target
service
systemctl daemon-reload > /dev/null 2>&1
for port in "${WsPorts[@]}"; do systemctl enable ws-proxy@$port > /dev/null 2>&1; systemctl restart ws-proxy@$port > /dev/null 2>&1; done
fase "Xray / V2Ray Core"
esperar_descargas
ui_info "Installing the stable Xray Core version compatible with Hiddify"
XRAY_VER="v26.3.27"
cat <<'EOF_XRAY_INSTALLER' > /usr/local/sbin/xray-install-version
#!/usr/bin/env bash
set -e
set -o pipefail
umask 077
version="${1:?Usage: xray-install-version VERSION}"
case "$(uname -m)" in
x86_64|amd64) asset="Xray-linux-64.zip" ;;
i386|i486|i586|i686) asset="Xray-linux-32.zip" ;;
aarch64|arm64) asset="Xray-linux-arm64-v8a.zip" ;;
armv7l|armv7*) asset="Xray-linux-arm32-v7a.zip" ;;
*) echo "Unsupported Xray architecture: $(uname -m)" >&2; exit 1 ;;
esac
tmp_dir=$(mktemp -d /tmp/xray-install.XXXXXX) || exit 1
trap 'rm -rf "$tmp_dir"' EXIT
base_url="https://github.com/XTLS/Xray-core/releases/download/${version}/${asset}"
cache_dir="/tmp/tomtunnel-cache"
desde_cache=0
if [ -s "$cache_dir/xray-${version}.zip" ] && [ -s "$cache_dir/xray-${version}.zip.dgst" ]; then
cp -f "$cache_dir/xray-${version}.zip" "$tmp_dir/xray.zip" 2>/dev/null &&
cp -f "$cache_dir/xray-${version}.zip.dgst" "$tmp_dir/xray.zip.dgst" 2>/dev/null && desde_cache=1
fi
if [ "$desde_cache" -eq 0 ]; then
wget -qO "$tmp_dir/xray.zip" "$base_url" 2>/dev/null || { echo "Xray download failed." >&2; exit 1; }
wget -qO "$tmp_dir/xray.zip.dgst" "$base_url.dgst" 2>/dev/null || { echo "Xray digest download failed." >&2; exit 1; }
fi
expected=$(awk -F'= *' 'toupper($1) ~ /SHA2-256/ {gsub(/[[:space:]]/, "", $2); print tolower($2); exit}' "$tmp_dir/xray.zip.dgst")
actual=$(sha256sum "$tmp_dir/xray.zip" | awk '{print tolower($1)}')
if [ -z "$expected" ] || [ "$actual" != "$expected" ]; then
[ "$desde_cache" -eq 1 ] || { echo "Xray SHA-256 verification failed." >&2; exit 1; }
rm -f "$cache_dir/xray-${version}.zip" "$cache_dir/xray-${version}.zip.dgst" 2>/dev/null
wget -qO "$tmp_dir/xray.zip" "$base_url" 2>/dev/null || { echo "Xray download failed." >&2; exit 1; }
wget -qO "$tmp_dir/xray.zip.dgst" "$base_url.dgst" 2>/dev/null || { echo "Xray digest download failed." >&2; exit 1; }
expected=$(awk -F'= *' 'toupper($1) ~ /SHA2-256/ {gsub(/[[:space:]]/, "", $2); print tolower($2); exit}' "$tmp_dir/xray.zip.dgst")
actual=$(sha256sum "$tmp_dir/xray.zip" | awk '{print tolower($1)}')
[ -n "$expected" ] && [ "$actual" = "$expected" ] || { echo "Xray SHA-256 verification failed after fresh download." >&2; exit 1; }
fi
unzip -tq "$tmp_dir/xray.zip" >/dev/null 2>&1 || { echo "Downloaded Xray archive is invalid." >&2; exit 1; }
mkdir -p "$tmp_dir/unpacked"
unzip -q "$tmp_dir/xray.zip" -d "$tmp_dir/unpacked" 2>/dev/null || exit 1
[ -f "$tmp_dir/unpacked/xray" ] || { echo "Xray binary missing from archive." >&2; exit 1; }
chmod 755 "$tmp_dir/unpacked/xray" > /dev/null 2>&1
if [ -s /etc/xray/config.json ]; then
"$tmp_dir/unpacked/xray" run -test -config /etc/xray/config.json > /dev/null 2>&1 || {
echo "The downloaded Xray version rejected the current configuration." >&2
exit 1
}
fi
install -m 755 "$tmp_dir/unpacked/xray" /usr/local/bin/xray.new > /dev/null 2>&1
mv -f /usr/local/bin/xray.new /usr/local/bin/xray > /dev/null 2>&1
EOF_XRAY_INSTALLER
chmod 700 /usr/local/sbin/xray-install-version
if ! step "Instalando V2Ray..." /usr/local/sbin/xray-install-version "$XRAY_VER"; then
echo -e "${RED}Could not install a verified Xray Core version ${XRAY_VER}.${NC}"
exit 1
fi
touch /etc/xray/vless.txt > /dev/null 2>&1
chmod 600 /etc/xray/vless.txt > /dev/null 2>&1
if [ "$USE_LETSENCRYPT" = true ]; then
XRAY_TLS_ALLOW_INSECURE="${XRAY_TLS_ALLOW_INSECURE:-0}"
XRAY_CERT_SOURCE="${XRAY_CERT_SOURCE:-letsencrypt}"
else
XRAY_TLS_ALLOW_INSECURE="${XRAY_TLS_ALLOW_INSECURE:-1}"
XRAY_CERT_SOURCE="${XRAY_CERT_SOURCE:-selfsigned}"
fi
{
printf 'XRAY_TLS_ALLOW_INSECURE=%q\n' "$XRAY_TLS_ALLOW_INSECURE"
printf 'XRAY_CERT_SOURCE=%q\n' "$XRAY_CERT_SOURCE"
} > /etc/xray/server.env
chmod 600 /etc/xray/server.env > /dev/null 2>&1
cat << 'EOF' > /etc/xray/config.json
{
"log": { "access": "none", "error": "/var/log/xray/error.log", "loglevel": "error" },
"inbounds": [
{
"tag": "vless-tls-dispatcher",
"port": 443,
"protocol": "vless",
"settings": {
"clients": [],
"decryption": "none",
"fallbacks": [
{ "path": "/httpupgrade", "dest": 10005, "xver": 2 },
{ "path": "/vless-tcp", "dest": 10007, "xver": 2 },
{ "path": "/vmess-hup", "dest": 10011, "xver": 2 },
{ "path": "/vmess-tcp", "dest": 10008, "xver": 2 },
{ "path": "/trojan", "dest": 10013, "xver": 2 },
{ "path": "/vless", "dest": 10003, "xver": 2 },
{ "path": "/vmess", "dest": 10009, "xver": 2 },
{ "alpn": "h2", "dest": 10444, "xver": 2 },
{ "dest": 666 }
]
},
"streamSettings": {
"network": "tcp",
"security": "tls",
"tlsSettings": {
"alpn": ["h2", "http/1.1"],
"certificates": [
{ "certificateFile": "/etc/xray/xray.crt", "keyFile": "/etc/xray/xray.key" }
]
},
"sockopt": { "tcpFastOpen": true }
}
},
{
"tag": "vless-tcp-http",
"listen": "127.0.0.1",
"port": 10007,
"protocol": "vless",
"settings": { "clients": [], "decryption": "none" },
"streamSettings": {
"network": "tcp",
"security": "none",
"tcpSettings": { "header": { "type": "http", "request": { "path": ["/vless-tcp"] } } },
"sockopt": { "acceptProxyProtocol": true, "tcpFastOpen": true }
}
},
{
"tag": "vless-tcp-80",
"listen": "127.0.0.1",
"port": 18080,
"protocol": "vless",
"settings": {
"clients": [],
"decryption": "none",
"fallbacks": [
{ "path": "/httpupgrade", "dest": 10005, "xver": 2 },
{ "path": "/vless-tcp", "dest": 10007, "xver": 2 },
{ "path": "/vmess-hup", "dest": 10011, "xver": 2 },
{ "path": "/vmess-tcp", "dest": 10008, "xver": 2 },
{ "path": "/trojan", "dest": 10013, "xver": 2 },
{ "path": "/vless", "dest": 10003, "xver": 2 },
{ "path": "/vmess", "dest": 10009, "xver": 2 },
{ "path": "/xhttp", "dest": 10004, "xver": 2 },
{ "path": "/vmess-xhttp", "dest": 10010, "xver": 2 },
{ "alpn": "h2", "dest": 10444, "xver": 2 },
{ "dest": 10080 }
]
},
"streamSettings": {
"network": "tcp",
"security": "none",
"sockopt": { "acceptProxyProtocol": true, "tcpFastOpen": true }
}
},
{
"tag": "vless-ws",
"listen": "127.0.0.1",
"port": 10003,
"protocol": "vless",
"settings": { "clients": [], "decryption": "none" },
"streamSettings": {
"network": "ws",
"security": "none",
"wsSettings": { "path": "/vless" },
"sockopt": { "acceptProxyProtocol": true, "tcpFastOpen": true }
}
},
{
"tag": "vless-xhttp",
"listen": "127.0.0.1",
"port": 10004,
"protocol": "vless",
"settings": { "clients": [], "decryption": "none" },
"streamSettings": {
"network": "xhttp",
"security": "none",
"xhttpSettings": { "path": "/xhttp", "mode": "auto" },
"sockopt": { "acceptProxyProtocol": true, "tcpFastOpen": true }
}
},
{
"tag": "vless-httpupgrade",
"listen": "127.0.0.1",
"port": 10005,
"protocol": "vless",
"settings": { "clients": [], "decryption": "none" },
"streamSettings": {
"network": "httpupgrade",
"security": "none",
"httpupgradeSettings": { "path": "/httpupgrade", "host": "" },
"sockopt": { "acceptProxyProtocol": true, "tcpFastOpen": true }
}
},
{
"tag": "vless-grpc",
"listen": "127.0.0.1",
"port": 10006,
"protocol": "vless",
"settings": { "clients": [], "decryption": "none" },
"streamSettings": {
"network": "grpc",
"security": "none",
"grpcSettings": { "serviceName": "grpc-svc" },
"sockopt": { "acceptProxyProtocol": true, "tcpFastOpen": true }
}
},
{
"tag": "vmess-tcp-http",
"listen": "127.0.0.1",
"port": 10008,
"protocol": "vmess",
"settings": { "clients": [] },
"streamSettings": {
"network": "tcp",
"security": "none",
"tcpSettings": { "header": { "type": "http", "request": { "path": ["/vmess-tcp"] } } },
"sockopt": { "acceptProxyProtocol": true, "tcpFastOpen": true }
}
},
{
"tag": "vmess-ws",
"listen": "127.0.0.1",
"port": 10009,
"protocol": "vmess",
"settings": { "clients": [] },
"streamSettings": {
"network": "ws",
"security": "none",
"wsSettings": { "path": "/vmess" },
"sockopt": { "acceptProxyProtocol": true, "tcpFastOpen": true }
}
},
{
"tag": "vmess-xhttp",
"listen": "127.0.0.1",
"port": 10010,
"protocol": "vmess",
"settings": { "clients": [] },
"streamSettings": {
"network": "xhttp",
"security": "none",
"xhttpSettings": { "path": "/vmess-xhttp", "mode": "auto" },
"sockopt": { "acceptProxyProtocol": true, "tcpFastOpen": true }
}
},
{
"tag": "vmess-httpupgrade",
"listen": "127.0.0.1",
"port": 10011,
"protocol": "vmess",
"settings": { "clients": [] },
"streamSettings": {
"network": "httpupgrade",
"security": "none",
"httpupgradeSettings": { "path": "/vmess-hup", "host": "" },
"sockopt": { "acceptProxyProtocol": true, "tcpFastOpen": true }
}
},
{
"tag": "vmess-grpc",
"listen": "127.0.0.1",
"port": 10012,
"protocol": "vmess",
"settings": { "clients": [] },
"streamSettings": {
"network": "grpc",
"security": "none",
"grpcSettings": { "serviceName": "vmess-grpc-svc" },
"sockopt": { "acceptProxyProtocol": true, "tcpFastOpen": true }
}
},
{
"tag": "trojan-ws",
"listen": "127.0.0.1",
"port": 10013,
"protocol": "trojan",
"settings": { "clients": [] },
"streamSettings": {
"network": "ws",
"security": "none",
"wsSettings": { "path": "/trojan" },
"sockopt": { "acceptProxyProtocol": true, "tcpFastOpen": true }
}
},
{
"tag": "vless-grpc-ntls",
"port": 8082,
"protocol": "vless",
"settings": { "clients": [], "decryption": "none" },
"streamSettings": {
"network": "grpc",
"security": "none",
"grpcSettings": { "serviceName": "grpc-svc" }
}
},
{
"tag": "vmess-grpc-ntls",
"port": 8083,
"protocol": "vmess",
"settings": { "clients": [] },
"streamSettings": {
"network": "grpc",
"security": "none",
"grpcSettings": { "serviceName": "vmess-grpc-svc" }
}
},
{
"tag": "vless-kcp-ntls",
"port": "8084",
"protocol": "vless",
"settings": { "clients": [], "decryption": "none" },
"streamSettings": {
"network": "mkcp",
"security": "none",
"kcpSettings": {
"mtu": 1350, "tti": 20, "uplinkCapacity": 5, "downlinkCapacity": 20,
"congestion": false, "readBufferSize": 2, "writeBufferSize": 2
}
}
},
{
"tag": "vmess-kcp-ntls",
"port": "8085",
"protocol": "vmess",
"settings": { "clients": [] },
"streamSettings": {
"network": "mkcp",
"security": "none",
"kcpSettings": {
"mtu": 1350, "tti": 20, "uplinkCapacity": 5, "downlinkCapacity": 20,
"congestion": false, "readBufferSize": 2, "writeBufferSize": 2
}
}
}
],
"outbounds": [
{ "protocol": "freedom", "settings": {} },
{ "protocol": "blackhole", "settings": {}, "tag": "blocked" }
]
}
EOF
chmod 600 /etc/xray/config.json > /dev/null 2>&1
mkdir -p /var/log/xray > /dev/null 2>&1
if ! /usr/local/bin/xray run -test -config /etc/xray/config.json > /dev/null 2>&1; then
echo -e "${RED}Xray configuration validation failed. Review the Xray error printed above.${NC}"
exit 1
fi
cat <<EOF > /etc/systemd/system/xray.service
[Unit]
Description=Xray Service
After=network.target nss-lookup.target
[Service]
User=root
CapabilityBoundingSet=CAP_NET_ADMIN CAP_NET_BIND_SERVICE
AmbientCapabilities=CAP_NET_ADMIN CAP_NET_BIND_SERVICE
NoNewPrivileges=true
ExecStart=/usr/local/bin/xray run -config /etc/xray/config.json
Restart=on-failure
RestartSec=2
LimitNPROC=10000
LimitNOFILE=1000000
[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload > /dev/null 2>&1
systemctl disable --now haproxy 2>/dev/null || true
systemctl enable xray > /dev/null 2>&1
systemctl restart xray > /dev/null 2>&1

fase "Standalone BHTTP protocol (port 8180)"

install_bhttp_phase() {

mkdir -p /etc/bhttp/bin > /dev/null 2>&1

case "$(uname -m)" in
    x86_64|amd64)   BHTTP_ARCH="amd64" ;;
    aarch64|arm64)  BHTTP_ARCH="arm64" ;;
    *)
        ui_aviso "Unsupported architecture for BHTTP: $(uname -m) (solo amd64/arm64). Stage skipped."
        return 1
        ;;
esac

if ss -lntp 2>/dev/null | grep -q ":${BHTTP_PORT1}[[:space:]]" && ! systemctl is-active --quiet bhttp-server; then
    ui_aviso "Port ${BHTTP_PORT1} is already in use by another service; no changes were made."
    ss -lntp 2>/dev/null | grep ":${BHTTP_PORT1}[[:space:]]"
    return 1
fi

for c in curl ss sysctl awk grep sed systemctl; do
    command -v "$c" >/dev/null 2>&1 || echo "Warning: required command is missing: '$c', BHTTP may not install correctly."
done

BHTTP_BACKUP_DIR="/var/backups/bhttp-tom"
mkdir -p "$BHTTP_BACKUP_DIR" > /dev/null 2>&1
BHTTP_BACKUP_STAMP="$(date +%Y%m%d-%H%M%S)"
[[ -x /etc/bhttp/bin/bhttp-server ]] && cp -a /etc/bhttp/bin/bhttp-server "${BHTTP_BACKUP_DIR}/engine-${BHTTP_BACKUP_STAMP}" 2>/dev/null || true
[[ -x /etc/bhttp/bin/bhttp-server ]] && cp -a /etc/bhttp/bin/bhttp-server "${BHTTP_BACKUP_DIR}/engine.previous" 2>/dev/null || true
[[ -f /etc/systemd/system/bhttp-server.service ]] && cp -a /etc/systemd/system/bhttp-server.service "${BHTTP_BACKUP_DIR}/unit-${BHTTP_BACKUP_STAMP}" 2>/dev/null || true

systemctl stop bhttp-server > /dev/null 2>&1 || true

BHTTP_FILENAME="bhttp-server-v2.4.1-btun-compat-keepalive-linux-${BHTTP_ARCH}"
BHTTP_URL="https://raw.githubusercontent.com/DIGITALTOMACADEMI/BHTTP-LIBS/refs/heads/main/${BHTTP_FILENAME}"

BHTTP_INSTALL_OK=0
ui_info "Descargando BHTTP: ${WHITE}${BHTTP_FILENAME}${NC}"
if curl -fsSL -o "/tmp/${BHTTP_FILENAME}" "$BHTTP_URL"; then
    chmod 755 "/tmp/${BHTTP_FILENAME}"
    if "/tmp/${BHTTP_FILENAME}" --self-test > /dev/null 2>&1; then
        install -m 755 "/tmp/${BHTTP_FILENAME}" /etc/bhttp/bin/bhttp-server
        BHTTP_INSTALL_OK=1
        ui_ok "Self-test BHP1 OK — motor instalado."
    else
        ui_aviso "The binary failed its self-test; the previous engine has been kept."
    fi
    rm -f "/tmp/${BHTTP_FILENAME}"
else
    ui_error "Failed to download BHTTP from ${BHTTP_URL}"
fi

if [[ "$BHTTP_INSTALL_OK" -ne 1 && -x "${BHTTP_BACKUP_DIR}/engine.previous" ]]; then
    ui_aviso "Restoring previous BHTTP engine (automatic rollback)..."
    cp -a "${BHTTP_BACKUP_DIR}/engine.previous" /etc/bhttp/bin/bhttp-server
    chmod 755 /etc/bhttp/bin/bhttp-server
fi

bhttp_mem_mb() { awk '/MemTotal:/ {printf "%d", $2/1024}' /proc/meminfo 2>/dev/null || echo 1024; }
bhttp_adaptive_sessions() {
    local m; m="$(bhttp_mem_mb)"
    if [ "$m" -lt 768 ]; then echo 512
    elif [ "$m" -lt 1536 ]; then echo 1024
    elif [ "$m" -lt 3072 ]; then echo 2048
    elif [ "$m" -lt 6144 ]; then echo 4096
    else echo 8192
    fi
}
BHTTP_MAX_SESSIONS="$(bhttp_adaptive_sessions)"

BHTTP_SYSCTL_FILE="/etc/sysctl.d/bhttp-performance.conf"
bhttp_sysctl_supported() { sysctl -N "$1" >/dev/null 2>&1; }
bhttp_append_sysctl() { local key="$1" val="$2"; bhttp_sysctl_supported "$key" && printf '%s = %s\n' "$key" "$val" >> "$BHTTP_SYSCTL_FILE"; }

cat > "$BHTTP_SYSCTL_FILE" <<'EOF'
EOF
bhttp_append_sysctl fs.file-max 1048576
bhttp_append_sysctl net.core.somaxconn 16384
bhttp_append_sysctl net.core.netdev_max_backlog 16384
bhttp_append_sysctl net.core.rmem_max 16777216
bhttp_append_sysctl net.core.wmem_max 16777216
bhttp_append_sysctl net.ipv4.tcp_rmem "4096 131072 16777216"
bhttp_append_sysctl net.ipv4.tcp_wmem "4096 131072 16777216"
bhttp_append_sysctl net.ipv4.ip_local_port_range "10240 65535"
bhttp_append_sysctl net.ipv4.tcp_max_syn_backlog 16384
bhttp_append_sysctl net.ipv4.tcp_max_tw_buckets 262144
bhttp_append_sysctl net.ipv4.tcp_fin_timeout 15
bhttp_append_sysctl net.ipv4.tcp_tw_reuse 1
bhttp_append_sysctl net.ipv4.tcp_slow_start_after_idle 0
bhttp_append_sysctl net.ipv4.tcp_fastopen 3
bhttp_append_sysctl net.ipv4.tcp_keepalive_time 60
bhttp_append_sysctl net.ipv4.tcp_keepalive_intvl 15
bhttp_append_sysctl net.ipv4.tcp_keepalive_probes 4
bhttp_append_sysctl net.ipv4.tcp_mtu_probing 1

command -v modprobe >/dev/null 2>&1 && modprobe tcp_bbr >/dev/null 2>&1 || true
if bhttp_sysctl_supported net.core.default_qdisc; then bhttp_append_sysctl net.core.default_qdisc fq; fi
if bhttp_sysctl_supported net.ipv4.tcp_available_congestion_control && \
   sysctl -n net.ipv4.tcp_available_congestion_control 2>/dev/null | grep -qw bbr; then
    bhttp_append_sysctl net.ipv4.tcp_congestion_control bbr
fi
sysctl -p "$BHTTP_SYSCTL_FILE" >/dev/null 2>&1 || true

cat > /etc/systemd/system/bhttp-server.service <<EOF
[Unit]
Description=BHTTP TOM_TUNNEL (internal SSH backend) port 8180
After=network-online.target ssh.service sshd.service
Wants=network-online.target
StartLimitIntervalSec=0
[Service]
Type=simple
User=root
ExecStart=/etc/bhttp/bin/bhttp-server --listen 0.0.0.0 --port $BHTTP_PORT1 --backend-host 127.0.0.1 --backend-port $SSH_Port1 --session-ttl 180 --max-sessions $BHTTP_MAX_SESSIONS --request-timeout 30 --read-wait-ms 2 --sequence-wait 6 --max-requests-per-conn 2048
Restart=always
RestartSec=1
TimeoutStopSec=15
KillSignal=SIGTERM
LimitNOFILE=524288
LimitNPROC=131072
TasksMax=infinity
OOMScoreAdjust=-300
[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload > /dev/null 2>&1
systemctl enable bhttp-server > /dev/null 2>&1
systemctl reset-failed bhttp-server > /dev/null 2>&1 || true
systemctl restart bhttp-server > /dev/null 2>&1

iptables -C INPUT -p tcp --dport $BHTTP_PORT1 -j ACCEPT 2>/dev/null || iptables -I INPUT -p tcp --dport $BHTTP_PORT1 -j ACCEPT > /dev/null 2>&1
if command -v netfilter-persistent >/dev/null 2>&1; then
    netfilter-persistent save > /dev/null 2>&1
elif command -v iptables-save >/dev/null 2>&1; then
    mkdir -p /etc/iptables > /dev/null 2>&1
    iptables-save > /etc/iptables/rules.v4 2>/dev/null
fi

sleep 0.5
if systemctl is-active --quiet bhttp-server && ss -lnt 2>/dev/null | grep -q ":${BHTTP_PORT1}[[:space:]]"; then
    echo "BHTTP: active and listening on :${BHTTP_PORT1} -> SSH 127.0.0.1:${SSH_Port1}"
else
    ui_error "BHTTP inactive on :${BHTTP_PORT1}. Check: journalctl -u bhttp-server -n 50"
fi

}
install_bhttp_phase

fase "Standalone HCR protocol (port ${HCR_PORT1})"

install_hcr_phase() {

mkdir -p /etc/hcr/bin > /dev/null 2>&1

case "$(uname -m)" in
    x86_64|amd64)   HCR_ARCH="amd64" ;;
    aarch64|arm64)  HCR_ARCH="arm64" ;;
    *)
        ui_aviso "Unsupported architecture for HCR: $(uname -m) (solo amd64/arm64). Stage skipped."
        return 1
        ;;
esac

if ss -lntp 2>/dev/null | grep -q ":${HCR_PORT1}[[:space:]]" && ! systemctl is-active --quiet hcr-server; then
    ui_aviso "Port ${HCR_PORT1} is already in use by another service; no changes were made."
    ss -lntp 2>/dev/null | grep ":${HCR_PORT1}[[:space:]]"
    return 1
fi

for c in curl ss awk grep sed systemctl; do
    command -v "$c" >/dev/null 2>&1 || echo "Warning: required command is missing: '$c', HCR may not install correctly."
done

HCR_BACKUP_DIR="/var/backups/hcr-tom"
mkdir -p "$HCR_BACKUP_DIR" > /dev/null 2>&1
HCR_BACKUP_STAMP="$(date +%Y%m%d-%H%M%S)"
[[ -x /etc/hcr/bin/hcr-server ]] && cp -a /etc/hcr/bin/hcr-server "${HCR_BACKUP_DIR}/engine-${HCR_BACKUP_STAMP}" 2>/dev/null || true
[[ -x /etc/hcr/bin/hcr-server ]] && cp -a /etc/hcr/bin/hcr-server "${HCR_BACKUP_DIR}/engine.previous" 2>/dev/null || true
[[ -f /etc/systemd/system/hcr-server.service ]] && cp -a /etc/systemd/system/hcr-server.service "${HCR_BACKUP_DIR}/unit-${HCR_BACKUP_STAMP}" 2>/dev/null || true

systemctl stop hcr-server > /dev/null 2>&1 || true

HCR_FILENAME="hcr-server-linux-${HCR_ARCH}"
HCR_URL="https://raw.githubusercontent.com/DIGITALTOMACADEMI/BHTTP-LIBS/refs/heads/main/${HCR_FILENAME}"

HCR_INSTALL_OK=0
if [[ -z "$HCR_URL" ]]; then
    ui_aviso "HCR_URL is not configured; stage skipped (set the download URL)."
    return 1
fi

ui_info "Descargando HCR: ${WHITE}${HCR_FILENAME}${NC}"
if curl -fsSL -o "/tmp/${HCR_FILENAME}" "$HCR_URL"; then
    chmod 755 "/tmp/${HCR_FILENAME}"
    if "/tmp/${HCR_FILENAME}" --help > /dev/null 2>&1; then
        install -m 755 "/tmp/${HCR_FILENAME}" /etc/hcr/bin/hcr-server
        HCR_INSTALL_OK=1
        ui_ok "Binario HCR verificado — motor instalado."
    else
        ui_aviso "The binary verification failed; the previous engine has been kept."
    fi
    rm -f "/tmp/${HCR_FILENAME}"
else
    ui_error "Failed to download HCR from ${HCR_URL}"
fi

if [[ "$HCR_INSTALL_OK" -ne 1 && -x "${HCR_BACKUP_DIR}/engine.previous" ]]; then
    ui_aviso "Restoring previous HCR engine (automatic rollback)..."
    cp -a "${HCR_BACKUP_DIR}/engine.previous" /etc/hcr/bin/hcr-server
    chmod 755 /etc/hcr/bin/hcr-server
fi

cat > /etc/systemd/system/hcr-server.service <<EOF
[Unit]
Description=HCR TCP relay (internal SSH backend) port ${HCR_PORT1}
After=network-online.target ssh.service sshd.service
Wants=network-online.target
StartLimitIntervalSec=0
[Service]
Type=simple
User=root
ExecStart=/etc/hcr/bin/hcr-server --listen :${HCR_PORT1} --target 127.0.0.1:${SSH_Port1} --transport plain --max-download-frame 6144 --download-poll-timeout 8s --session-timeout 2m --session-stats-interval 0 --max-connections 2048 --max-sessions 32 --max-sessions-per-ip 16
Restart=on-failure
RestartSec=2s
LimitNOFILE=131072
NoNewPrivileges=true
[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload > /dev/null 2>&1
systemctl enable hcr-server > /dev/null 2>&1
systemctl reset-failed hcr-server > /dev/null 2>&1 || true
systemctl restart hcr-server > /dev/null 2>&1

iptables -C INPUT -p tcp --dport $HCR_PORT1 -j ACCEPT 2>/dev/null || iptables -I INPUT -p tcp --dport $HCR_PORT1 -j ACCEPT > /dev/null 2>&1
if command -v netfilter-persistent >/dev/null 2>&1; then
    netfilter-persistent save > /dev/null 2>&1
elif command -v iptables-save >/dev/null 2>&1; then
    mkdir -p /etc/iptables > /dev/null 2>&1
    iptables-save > /etc/iptables/rules.v4 2>/dev/null
fi

sleep 0.5
if systemctl is-active --quiet hcr-server && ss -lnt 2>/dev/null | grep -q ":${HCR_PORT1}[[:space:]]"; then
    echo "HCR: active and listening on :${HCR_PORT1} -> SSH 127.0.0.1:${SSH_Port1}"
else
    ui_error "HCR inactive on :${HCR_PORT1}. Check: journalctl -u hcr-server -n 50"
fi

}
install_hcr_phase

fase "Enrutador HTTP/2 interno (HAProxy)"
cat <<'EOF_H2_ROUTER' > /etc/haproxy/haproxy.cfg
global
    log /dev/log local0
    maxconn 100000
    daemon

defaults
    log global
    mode tcp
    option dontlognull
    timeout connect 5s
    timeout client 1h
    timeout server 1h
    timeout tunnel 1h

frontend h2_internal_router
    bind 127.0.0.1:10444 accept-proxy proto h2
    mode http

    use_backend vless_grpc_h2 if { path_beg /grpc-svc/ }
    use_backend vmess_grpc_h2 if { path_beg /vmess-grpc-svc/ }
    use_backend vless_xhttp_h2 if { path_beg /xhttp }
    use_backend vmess_xhttp_h2 if { path_beg /vmess-xhttp }
    default_backend reject_h2

frontend public_ports_router
    bind 0.0.0.0:80
    bind 0.0.0.0:8080
    bind 0.0.0.0:8880
    bind 0.0.0.0:8081
    mode tcp

    tcp-request inspect-delay 10s
    tcp-request content accept if { req_ssl_hello_type 1 }
    tcp-request content accept if HTTP

    acl is_xhttp payload(0,400) -m sub /xhttp
    acl is_vmess_xhttp payload(0,400) -m sub /vmess-xhttp
    acl is_grpc payload(0,400) -m sub /grpc-svc/
    acl is_vmess_grpc payload(0,400) -m sub /vmess-grpc-svc/

    use_backend vless_xhttp_tcp if is_xhttp
    use_backend vmess_xhttp_tcp if is_vmess_xhttp
    use_backend vless_grpc_tcp if is_grpc
    use_backend vmess_grpc_tcp if is_vmess_grpc
    
    default_backend xray_plain_dispatcher

backend vless_grpc_h2
    mode http
    server xray 127.0.0.1:10006 send-proxy-v2 proto h2

backend vmess_grpc_h2
    mode http
    server xray 127.0.0.1:10012 send-proxy-v2 proto h2

backend vless_xhttp_h2
    mode http
    server xray 127.0.0.1:10004 send-proxy-v2 proto h2

backend vmess_xhttp_h2
    mode http
    server xray 127.0.0.1:10010 send-proxy-v2 proto h2

backend vless_grpc_tcp
    mode tcp
    server xray 127.0.0.1:10006 send-proxy-v2

backend vmess_grpc_tcp
    mode tcp
    server xray 127.0.0.1:10012 send-proxy-v2

backend vless_xhttp_tcp
    mode tcp
    server xray 127.0.0.1:10004 send-proxy-v2

backend vmess_xhttp_tcp
    mode tcp
    server xray 127.0.0.1:10010 send-proxy-v2

backend xray_plain_dispatcher
    mode tcp
    server xray 127.0.0.1:18080 send-proxy-v2

backend reject_h2
    mode http
    http-request return status 404
EOF_H2_ROUTER

if ! haproxy -c -f /etc/haproxy/haproxy.cfg > /dev/null 2>&1; then
echo -e "${RED}Internal HTTP/2 router validation failed.${NC}"
exit 1
fi
mkdir -p /etc/systemd/system/haproxy.service.d > /dev/null 2>&1
cat <<'EOF_H2_UNIT' > /etc/systemd/system/haproxy.service.d/xray-order.conf
[Unit]
After=xray.service network-online.target
Wants=xray.service network-online.target
EOF_H2_UNIT
systemctl daemon-reload > /dev/null 2>&1
systemctl enable haproxy > /dev/null 2>&1
systemctl restart haproxy > /dev/null 2>&1
fase "Automatic account expiration tasks"
cat <<'EOF_EXP' > /usr/local/bin/exp-check
set -o pipefail
umask 077
now=$(date +%Y-%m-%d)
CONFIG="/etc/xray/config.json"
[ -s "$CONFIG" ] || exit 0
exec 9>/run/lock/xray-config.lock
flock -w 30 9 || { logger -t xray-exp "Timed out waiting for the Xray config lock"; exit 1; }
work_dir=$(mktemp -d /tmp/xray-exp.XXXXXX) || exit 1
trap 'rm -rf "$work_dir"' EXIT
mapfile -t expired_users < <(
for proto in vless vmess trojan; do
db="/etc/xray/${proto}.txt"
[ -f "$db" ] && awk -v d="$now" '$3 < d {print $1}' "$db"
done | sort -u
)
[ "${#expired_users[@]}" -gt 0 ] || exit 0
expired_json=$(printf '%s\n' "${expired_users[@]}" | jq -R . | jq -s .) || exit 1
jq --argjson expired "$expired_json" '
(.inbounds[] | select(((.settings.clients? // null) | type) == "array") | .settings.clients) |=
map(. as $client | select(($expired | index($client.email)) == null)) |
(.inbounds[] | select(((.settings.users? // null) | type) == "array") | .settings.users) |=
map(. as $user | select(($expired | index($user.email)) == null))
' "$CONFIG" > "$work_dir/config.json" || exit 1
if ! /usr/local/bin/xray run -test -config "$work_dir/config.json" >/dev/null 2>&1; then
logger -t xray-exp "Refusing expiry update: generated Xray config failed validation"
exit 1
fi
cp -p "$CONFIG" "$work_dir/config.backup" || exit 1
install -m 600 "$work_dir/config.json" "$CONFIG" || exit 1
if ! systemctl restart xray; then
install -m 600 "$work_dir/config.backup" "$CONFIG"
systemctl restart xray || true
logger -t xray-exp "Expiry update rolled back because Xray failed to restart"
exit 1
fi
for proto in vless vmess trojan; do
db="/etc/xray/${proto}.txt"
[ -f "$db" ] || continue
awk -v d="$now" '$3 >= d {print}' "$db" > "$work_dir/${proto}.txt" || exit 1
install -m 600 "$work_dir/${proto}.txt" "$db" || exit 1
done
EOF_EXP
chmod +x /usr/local/bin/exp-check > /dev/null 2>&1
echo "0 0 * * * root /usr/local/bin/exp-check >/dev/null 2>&1" > /etc/cron.d/xray-expiry
cat <<'EOF_HYST_EXP' > /usr/local/bin/hysteria-exp
now=$(date +%Y-%m-%d)
USER_DB="/etc/hysteria/users.txt"
CONFIG="/etc/hysteria/config.json"
changed=0
if [ -f "$USER_DB" ]; then
mapfile -t expired_users < <(awk -v d="$now" '$2 < d {print $1}' "$USER_DB")
for user in "${expired_users[@]}"; do
jq ".inbounds[0].users |= map(select(.auth_str != \"$user\"))" "$CONFIG" > /tmp/h.json && mv /tmp/h.json "$CONFIG"
sed -i "/^$user /d" "$USER_DB"
changed=1
done
if [ "$changed" -eq 1 ]; then
systemctl restart hysteria-server
fi
fi
EOF_HYST_EXP
chmod +x /usr/local/bin/hysteria-exp > /dev/null 2>&1
echo "0 0 * * * root /usr/local/bin/hysteria-exp >/dev/null 2>&1" > /etc/cron.d/hysteria-expiry
cat <<'EOF_HYST2_EXP' > /usr/local/bin/hysteria2-exp
now=$(date +%Y-%m-%d)
user_db="/etc/hysteria2/users.txt"
if [ -f "$user_db" ]; then
exec 9>/run/lock/hysteria2-config.lock
flock 9
awk -v d="$now" '$3 >= d' "$user_db" > "${user_db}.tmp" && mv "${user_db}.tmp" "$user_db"
fi
EOF_HYST2_EXP
chmod 755 /usr/local/bin/hysteria2-exp > /dev/null 2>&1
echo "5 0 * * * root /usr/local/bin/hysteria2-exp >/dev/null 2>&1" > /etc/cron.d/hysteria2-expiry
cat <<'EOF_ZIVPN_EXP' > /usr/local/bin/zivpn-exp
now=$(date +%Y-%m-%d)
ZIVPN_USER_DB="/etc/zivpn/users.txt"
ZIVPN_CONFIG="/etc/zivpn/config.json"
changed=0
if [ -f "$ZIVPN_USER_DB" ]; then
mapfile -t expired_users < <(awk '$2 < "'"$now"'" && ($3=="" || $3=="active") {print $1}' "$ZIVPN_USER_DB")
for user in "${expired_users[@]}"; do
jq --arg u "$user" '.auth.config |= map(select(. != $u))' "$ZIVPN_CONFIG" > /tmp/z.json && mv /tmp/z.json "$ZIVPN_CONFIG"
awk -v u="$user" 'BEGIN{OFS=" "} $1==u{$3="inactive"} {print}' "$ZIVPN_USER_DB" > /tmp/zdb.$$ && mv /tmp/zdb.$$ "$ZIVPN_USER_DB"
changed=1
done
if [ "$changed" -eq 1 ]; then
systemctl restart zivpn.service
fi
fi
EOF_ZIVPN_EXP
chmod +x /usr/local/bin/zivpn-exp > /dev/null 2>&1
echo "0 0 * * * root /usr/local/bin/zivpn-exp >/dev/null 2>&1" > /etc/cron.d/zivpn-expiry
fase "Nginx, Squid and service monitor"
rm -rf /home/vps/public_html /etc/nginx/sites-* /etc/nginx/nginx.conf > /dev/null 2>&1; mkdir -p /home/vps/public_html > /dev/null 2>&1
cat <<'myNginxC' > /etc/nginx/nginx.conf
user www-data; worker_processes auto; pid /var/run/nginx.pid;
events { multi_accept on; worker_connections 8192; }
http { gzip on; gzip_vary on; gzip_comp_level 5; gzip_types text/plain application/x-javascript text/xml text/css; autoindex on; sendfile on; tcp_nopush on; tcp_nodelay on; keepalive_timeout 65; types_hash_max_size 2048; server_tokens off; include /etc/nginx/mime.types; default_type application/octet-stream; access_log /var/log/nginx/access.log; error_log /var/log/nginx/error.log; client_max_body_size 32M; client_header_buffer_size 8m; large_client_header_buffers 8 8m; fastcgi_buffer_size 8m; fastcgi_buffers 8 8m; fastcgi_read_timeout 600; include /etc/nginx/conf.d/*.conf; }
myNginxC
cat <<'myvpsC' > /etc/nginx/conf.d/vps.conf
server { listen Nginx_Port; server_name 127.0.0.1 localhost; root /home/vps/public_html; location / { try_files $uri $uri/ /index.php?$args; } }
myvpsC
sed -i "s|Nginx_Port|$Nginx_Port|g" /etc/nginx/conf.d/vps.conf > /dev/null 2>&1
systemctl restart "$NGINX_SERVICE" > /dev/null 2>&1
rm -rf /etc/squid/squid.con* > /dev/null 2>&1
cat <<'mySquid' > /etc/squid/squid.conf
acl server dst IP-ADDRESS/32 localhost
acl ports_ port 14 22 53 21 8081 25 8000 3128 443 80 8080 8880 2082 2086 36712
http_port Squid_Port1
http_port Squid_Port2
http_access allow server
http_access deny all
http_access allow all
visible_hostname IP-ADDRESS
mySquid
sed -i "s|IP-ADDRESS|$IPADDR|g" /etc/squid/squid.conf > /dev/null 2>&1; sed -i "s|Squid_Port1|$Squid_Port1|g" /etc/squid/squid.conf > /dev/null 2>&1; sed -i "s|Squid_Port2|$Squid_Port2|g" /etc/squid/squid.conf > /dev/null 2>&1
systemctl restart "$SQUID_SERVICE" > /dev/null 2>&1
mkdir -p /etc/tomtunnel/health > /dev/null 2>&1
cat <<'ServiceChecker' > /etc/tomtunnel/service_checker.sh
MYID="MYCHATID"; KEY="MYBOTID"; URL="https://api.telegram.org/bot${KEY}/sendMessage"
send_telegram_message() { curl -s --max-time 10 --retry 5 --retry-delay 2 --retry-max-time 10 -d "chat_id=${MYID}&text=$1&disable_web_page_preview=true&parse_mode=markdown" "${URL}" >/dev/null 2>&1; }
server_ip="IPADDRESS"; datenow=$(date +"%Y-%m-%d %T"); IPCOUNTRY=$(curl -s "https://freeipapi.com/api/json/${server_ip}" | jq -r '.countryName')
STATE_DIR="/etc/tomtunnel/health"
check_port() { ss -lnt | awk '{print $4}' | grep -q ":$1$"; }
mark_fail() { local f="$STATE_DIR/$1.fail"; local n=0; [ -f "$f" ] && n=$(cat "$f"); n=$((n+1)); echo "$n" > "$f"; echo "$n"; }
clear_fail() { rm -f "$STATE_DIR/$1.fail"; }
restart_after_3_fails() {
local fails=$(mark_fail "$1")
if [ "$fails" -ge 3 ]; then
systemctl restart "$2" >/dev/null 2>&1
send_telegram_message "Service *$2* was offline or missing port(s) *$3* on server *${IPCOUNTRY}* ($server_ip). It has been auto-restarted at *${datenow}*."
clear_fail "$1"
fi
}
if check_port SSHPORT1 && check_port SSHPORT2 && systemctl is-active --quiet ssh; then clear_fail ssh; else restart_after_3_fails ssh ssh "SSHPORT1,SSHPORT2"; fi
if check_port STUNNELPORT && systemctl is-active --quiet stunnel4; then clear_fail stunnel4; else restart_after_3_fails stunnel4 stunnel4 "STUNNELPORT"; fi
if check_port SSLHPORT && systemctl is-active --quiet sslh; then clear_fail sslh; else restart_after_3_fails sslh sslh "SSLHPORT"; fi
if check_port SQUIDPORT1 && check_port SQUIDPORT2 && systemctl is-active --quiet squid; then clear_fail squid; else restart_after_3_fails squid squid "SQUIDPORT1,SQUIDPORT2"; fi
if check_port NGINXPORT && systemctl is-active --quiet nginx; then clear_fail nginx; else restart_after_3_fails nginx nginx "NGINXPORT"; fi
for port in 10080 25 2082 2086; do if check_port $port && systemctl is-active --quiet ws-proxy@$port; then clear_fail ws-proxy-$port; else restart_after_3_fails ws-proxy-$port ws-proxy@$port "$port"; fi; done
if check_port 443 && systemctl is-active --quiet xray; then clear_fail xray; else restart_after_3_fails xray xray "443, 80"; fi
if systemctl is-active --quiet hysteria-server; then clear_fail hysteria-server; else restart_after_3_fails hysteria-server hysteria-server "UDP"; fi
ServiceChecker
chmod 755 /etc/tomtunnel/service_checker.sh > /dev/null 2>&1
sed -i "s|MYCHATID|$My_Chat_ID|g" /etc/tomtunnel/service_checker.sh > /dev/null 2>&1
sed -i "s|MYBOTID|$My_Bot_Key|g" /etc/tomtunnel/service_checker.sh > /dev/null 2>&1
sed -i "s|IPADDRESS|$IPADDR|g" /etc/tomtunnel/service_checker.sh > /dev/null 2>&1
sed -i "s|STUNNELPORT|$Stunnel_Port_Num|g" /etc/tomtunnel/service_checker.sh > /dev/null 2>&1
sed -i "s|SSLHPORT|$MainPort|g" /etc/tomtunnel/service_checker.sh > /dev/null 2>&1
sed -i "s|SQUIDPORT1|$Squid_Port1|g" /etc/tomtunnel/service_checker.sh > /dev/null 2>&1
sed -i "s|SQUIDPORT2|$Squid_Port2|g" /etc/tomtunnel/service_checker.sh > /dev/null 2>&1
sed -i "s|NGINXPORT|$Nginx_Port|g" /etc/tomtunnel/service_checker.sh > /dev/null 2>&1
sed -i "s|SSHPORT1|$SSH_Port1|g" /etc/tomtunnel/service_checker.sh > /dev/null 2>&1
sed -i "s|SSHPORT2|$SSH_Port2|g" /etc/tomtunnel/service_checker.sh > /dev/null 2>&1
echo "*/3 * * * * root /bin/bash /etc/tomtunnel/service_checker.sh >/dev/null 2>&1" > /etc/cron.d/service-checker
mkdir -p /etc/tomtunnel > /dev/null 2>&1
touch /etc/tomtunnel/ssh_limits.txt > /dev/null 2>&1
cat <<'SSHLimitChecker' > /etc/tomtunnel/ssh_limit_checker.sh
DB="/etc/tomtunnel/ssh_limits.txt"
[ -s "$DB" ] || exit 0
while read -r suser slimit; do
[ -z "$suser" ] && continue
[[ "$slimit" =~ ^[0-9]+$ ]] || continue
[ "$slimit" -le 0 ] && continue
id "$suser" >/dev/null 2>&1 || continue
mapfile -t sessions < <(ps -u "$suser" -o pid=,etimes=,cmd= 2>/dev/null | awk '$0 ~ /sshd/ {print $1" "$2}')
count=${#sessions[@]}
[ "$count" -le "$slimit" ] && continue
excess=$((count - slimit))
mapfile -t sorted < <(printf '%s\n' "${sessions[@]}" | sort -k2,2n)
for ((i=0; i<excess; i++)); do
pid=$(awk '{print $1}' <<< "${sorted[$i]}")
[ -n "$pid" ] && kill -9 "$pid" 2>/dev/null
done
done < "$DB"
SSHLimitChecker
chmod 755 /etc/tomtunnel/ssh_limit_checker.sh > /dev/null 2>&1
echo "* * * * * root /bin/bash /etc/tomtunnel/ssh_limit_checker.sh >/dev/null 2>&1" > /etc/cron.d/ssh-limit-checker
rm -f /etc/logrotate.d/rsyslog > /dev/null 2>&1
cat <<'logrotate' > /etc/logrotate.d/rsyslog
/var/log/syslog /var/log/kern.log /var/log/auth.log /var/log/xray/access.log /var/log/xray/error.log { rotate 7; daily; missingok; notifempty; compress; delaycompress; sharedscripts; postrotate; /usr/lib/rsyslog/rsyslog-rotate; endscript; }
logrotate
chown root:root /var/log > /dev/null 2>&1; chmod 755 /var/log > /dev/null 2>&1; chown syslog:adm /var/log/syslog > /dev/null 2>&1; chmod 640 /var/log/syslog > /dev/null 2>&1
echo "*/5 * * * * root /usr/sbin/logrotate -v -f /etc/logrotate.d/rsyslog >/dev/null 2>&1" > /etc/cron.d/logrotate
echo "0 3 * * * root sync; echo 3 > /proc/sys/vm/drop_caches" > /etc/cron.d/drop-cache
fase "Kernel, network and limits optimization"
modprobe nf_conntrack 2>/dev/null || true; echo "nf_conntrack" > /etc/modules-load.d/freenet.conf
cat <<'SYSCTL' > /etc/sysctl.d/99-freenet-tuning.conf
fs.file-max = 1048576
net.core.somaxconn = 65535
net.core.netdev_max_backlog = 16384
net.ipv4.ip_local_port_range = 1024 65000
net.ipv4.tcp_max_syn_backlog = 8192
net.ipv4.tcp_fin_timeout = 15
net.ipv4.tcp_tw_reuse = 1
net.ipv4.tcp_keepalive_time = 600
net.ipv4.tcp_keepalive_intvl = 60
net.ipv4.tcp_keepalive_probes = 10
net.ipv4.tcp_window_scaling = 1
net.ipv4.tcp_mtu_probing = 1
net.netfilter.nf_conntrack_max = 2097152
net.netfilter.nf_conntrack_tcp_timeout_established = 1200
net.netfilter.nf_conntrack_udp_timeout = 60
SYSCTL
sysctl --system > /dev/null 2>&1 || true
mkdir -p /etc/security/limits.d > /dev/null 2>&1
cat <<'LIMITS' > /etc/security/limits.d/99-freenet.conf
* soft nofile 1048576
* hard nofile 1048576
root soft nofile 1048576
root hard nofile 1048576
LIMITS
fase "SlowDNS"
rm -rf /etc/slowdns > /dev/null 2>&1; mkdir -m 777 /etc/slowdns > /dev/null 2>&1
cat > /etc/slowdns/server.key << END
$Serverkey
END
cat > /etc/slowdns/server.pub << END
$Serverpub
END
usar_cache "sldns-server" /etc/slowdns/sldns-server "https://raw.githubusercontent.com/fisabiliyusri/SLDNS/main/slowdns/sldns-server"
chmod +x /etc/slowdns/server.key /etc/slowdns/server.pub /etc/slowdns/sldns-server > /dev/null 2>&1
iptables -C INPUT -p udp --dport 53 -j ACCEPT 2>/dev/null || iptables -I INPUT -p udp --dport 53 -j ACCEPT > /dev/null 2>&1
cat > /etc/systemd/system/server-sldns.service << END
[Unit]
Description=Server SlowDNS
After=network.target
[Service]
ExecStart=/etc/slowdns/sldns-server -udp :53 -privkey-file /etc/slowdns/server.key $Nameserver 127.0.0.1:$SSH_Port2
Restart=on-failure
[Install]
WantedBy=multi-user.target
END
systemctl daemon-reload > /dev/null 2>&1; systemctl enable server-sldns > /dev/null 2>&1; systemctl restart server-sldns > /dev/null 2>&1
fase "Cloudflare WARP and Hysteria v1 Core"
instalar_warp() {
local codename
codename="$(lsb_release -cs 2>/dev/null)"
[ -z "$codename" ] && codename="${VERSION_CODENAME:-stable}"
curl -fsSL --connect-timeout 10 --max-time 60 https://pkg.cloudflareclient.com/pubkey.gpg \
| gpg --yes --dearmor --output /usr/share/keyrings/cloudflare-warp-archive-keyring.gpg > /dev/null 2>&1
echo "deb [signed-by=/usr/share/keyrings/cloudflare-warp-archive-keyring.gpg] https://pkg.cloudflareclient.com/ ${codename} main" \
| tee /etc/apt/sources.list.d/cloudflare-client.list > /dev/null 2>&1
apt-get update \
-o Dir::Etc::sourcelist="sources.list.d/cloudflare-client.list" \
-o Dir::Etc::sourceparts="-" \
-o APT::Get::List-Cleanup="0" > /dev/null 2>&1
apt-get install "${APT_OPC[@]}" -qq cloudflare-warp > /dev/null 2>&1 || return 1
return 0
}
configurar_warp() {
warp-cli --accept-tos disconnect 2>/dev/null || true
warp-cli --accept-tos registration delete 2>/dev/null || true
warp-cli --accept-tos registration new 2>/dev/null || warp-cli --accept-tos register > /dev/null 2>&1
warp-cli --accept-tos mode proxy > /dev/null 2>&1
warp-cli --accept-tos proxy port 40000 > /dev/null 2>&1
warp-cli --accept-tos connect > /dev/null 2>&1
sleep 2
return 0
}
step "Instalando Cloudflare WARP" instalar_warp
step "Registrando y conectando WARP (proxy 40000)" configurar_warp
ARCH=$(uname -m)
case $ARCH in
x86_64)
SUFFIX="amd64"
;;
aarch64)
SUFFIX="arm64"
;;
armv7l|armv6l)
SUFFIX="armel"
;;
*)
echo -e "${RED}Unsupported architecture: $ARCH${NC}"
exit 1
;;
esac
esperar_descargas
usar_cache "sing-box-${SINGBOX_VER}-${SUFFIX}.deb" /tmp/sing-box.deb \
"https://github.com/SagerNet/sing-box/releases/download/v${SINGBOX_VER}/sing-box_${SINGBOX_VER}_linux_${SUFFIX}.deb"
if [ ! -s /tmp/sing-box.deb ]; then
ui_error "${RED}Could not download the sing-box package for ${SUFFIX}${NC}"
exit 1
fi
dpkg -i /tmp/sing-box.deb > /dev/null 2>&1
apt-mark hold sing-box > /dev/null 2>&1
rm -f /tmp/sing-box.deb > /dev/null 2>&1
mkdir -p /etc/hysteria > /dev/null 2>&1
HYST_PORT="${UDP_PORT##*:}"
cat << EOF > /etc/hysteria/hysteria.crt
Certificate:
Data:
Version: 3 (0x2)
Serial Number: 40:26:da:91:18:2b:77:9c:85:6a:0c:bb:ca:90:53:fe
Signature Algorithm: sha256WithRSAEncryption
Issuer: CN=KobZ
Validity
Not Before: Jul 22 22:23:55 2020 GMT
Not After : Jul 20 22:23:55 2030 GMT
Subject: CN=server
Subject Public Key Info:
Public Key Algorithm: rsaEncryption
RSA Public-Key: (1024 bit)
Modulus:
00:ce:35:23:d8:5d:9f:b6:9b:cb:6a:89:e1:90:af:
42:df:5f:f8:bd:ad:a7:78:9a:ca:20:f0:3d:5b:d6:
c9:ef:4c:4a:99:96:c3:38:fd:59:b4:d7:65:ed:d4:
a7:fa:ab:03:e2:be:88:2f:ca:fc:90:dd:b0:b7:bc:
23:cb:83:ac:36:e2:01:57:69:64:b8:e1:9e:51:f0:
a6:9d:13:d9:92:6b:4d:04:a6:10:64:a3:3f:6b:ff:
fe:32:ac:91:63:c2:71:24:be:9e:76:4f:87:cc:3a:
03:a1:9e:48:3f:11:92:33:3b:19:16:9c:d0:5d:16:
ee:c1:42:67:99:47:66:67:67
Exponent: 65537 (0x10001)
X509v3 extensions:
X509v3 Basic Constraints: CA:FALSE
X509v3 Subject Key Identifier: 6B:08:C0:64:10:71:A8:32:7F:0B:FE:1E:98:1F:BD:72:74:0F:C8:66
X509v3 Authority Key Identifier: keyid:64:49:32:6F:FE:66:62:F1:57:4D:BB:91:A8:5D:BD:26:3E:51:A4:D2
DirName:/CN=KobZ
serial:01:A4:01:02:93:12:D9:D6:01:A9:83:DC:03:73:DA:ED:C8:E3:C3:B7
X509v3 Extended Key Usage: TLS Web Server Authentication
X509v3 Key Usage: Digital Signature, Key Encipherment
X509v3 Subject Alternative Name: DNS:server
Signature Algorithm: sha256WithRSAEncryption
a1:3e:ac:83:0b:e5:5d:ca:36:b7:d0:ab:d0:d9:73:66:d1:62:
88:ce:3d:47:9e:08:0b:a0:5b:51:13:fc:7e:d7:6e:17:0e:bd:
f5:d9:a9:d9:06:78:52:88:5a:e5:df:d3:32:22:4a:4b:08:6f:
b1:22:80:4f:19:d1:5f:9d:b6:5a:17:f7:ad:70:a9:04:00:ff:
fe:84:aa:e1:cb:0e:74:c0:1a:75:0b:3e:98:90:1d:22:ba:a4:
7a:26:65:7d:d1:3b:5c:45:a1:77:22:ed:b6:6b:18:a3:c4:ee:
3e:06:bb:0b:ec:12:ac:16:a5:50:b3:ed:46:43:87:72:fd:75:8c:38
-----BEGIN CERTIFICATE-----
MIICVDCCAb2gAwIBAgIQQCbakRgrd5yFagy7ypBT/jANBgkqhkiG9w0BAQsFADAP
MQ0wCwYDVQQDDARLb2JaMB4XDTIwMDcyMjIyMjM1NVoXDTMwMDcyMDIyMjM1NVow
ETEPMA0GA1UEAwwGc2VydmVyMIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQDO
NSPYXZ+2m8tqieGQr0LfX/i9rad4msog8D1b1snvTEqZlsM4/Vm012Xt1Kf6qwPi
vogvyvyQ3bC3vCPLg6w24gFXaWS44Z5R8KadE9mSa00EphBkoz9r//4yrJFjwnEk
vp52T4fMOgOhnkg/EZIzOxkWnNBdFu7BQmeZR2ZnZwIDAQABo4GuMIGrMAkGA1Ud
EwQCMAAwHQYDVR0OBBYEFGsIwGQQcagyfwv+HpgfvXJ0D8hmMEoGA1UdIwRDMEGA
FGRJMm/+ZmLxV027kahdvSY+UaTSoROkETAPMQ0wCwYDVQQDDARLb2JaghQBpAEC
kxLZ1gGpg9wDc9rtyOPDtzATBgNVHSUEDDAKBggrBgEFBQcDATALBgNVHQ8EBAMC
BaAwEQYDVR0RBAowCIIGc2VydmVyMA0GCSqGSIb3DQEBCwUAA4GBAKE+rIML5V3K
NrfQq9DZc2bRYojOPUeeCAugW1ET/H7XbhcOvfXZqdkGeFKIWuXf0zIiSksIb7Ei
gE8Z0V+dtloX961wqQQA//6EquHLDnTAGnULPpiQHSK6pHomZX3RO1xFoXci7bZr
GKPE7j4GuwvsEqwWpVCz7UZDh3L9dYw4
-----END CERTIFICATE-----
EOF
cat << EOF > /etc/hysteria/hysteria.key
-----BEGIN PRIVATE KEY-----
MIICdQIBADANBgkqhkiG9w0BAQEFAASCAl8wggJbAgEAAoGBAM41I9hdn7aby2qJ
4ZCvQt9f+L2tp3iayiDwPVvWye9MSpmWwzj9WbTXZe3Up/qrA+K+iC/K/JDdsLe8
I8uDrDbiAVdpZLjhnlHwpp0T2ZJrTQSmEGSjP2v//jKskWPCcSS+nnZPh8w6A6Ge
SD8RkjM7GRac0F0W7sFCZ5lHZmdnAgMBAAECgYAFNrC+UresDUpaWjwaxWOidDG8
0fwu/3Lm3Ewg21BlvX8RXQ94jGdNPDj2h27r1pEVlY2p767tFr3WF2qsRZsACJpI
qO1BaSbmhek6H++Fw3M4Y/YY+JD+t1eEBjJMa+DR5i8Vx3AE8XOdTXmkl/xK4jaB
EmLYA7POyK+xaDCeEQJBAPJadiYd3k9OeOaOMIX+StCs9OIMniRz+090AJZK4CMd
jiOJv0mbRy945D/TkcqoFhhScrke9qhgZbgFj11VbDkCQQDZ0aKBPiZdvDMjx8WE
y7jaltEDINTCxzmjEBZSeqNr14/2PG0X4GkBL6AAOLjEYgXiIvwfpoYE6IIWl3re
ebCfAkAHxPimrixzVGux0HsjwIw7dl//YzIqrwEugeSG7O2Ukpz87KySOoUks3Z1
yV2SJqNWskX1Q1Xa/gQkyyDWeCeZAkAbyDBI+ctc8082hhl8WZunTcs08fARM+X3
FWszc+76J1F2X7iubfIWs6Ndw95VNgd4E2xDATNg1uMYzJNgYvcTAkBoE8o3rKkp
em2n0WtGh6uXI9IC29tTQGr3jtxLckN/l9KsJ4gabbeKNoes74zdena1tRdfGqUG
JQbf7qSE3mg2
-----END PRIVATE KEY-----
EOF
cat > /etc/hysteria/config.json <<EOF
{
"log": { "level": "fatal" },
"inbounds": [
{
"type": "hysteria",
"tag": "hy1-inbound",
"listen": "::",
"listen_port": $HYST_PORT,
"up_mbps": 100, "down_mbps": 100,
"obfs": "$OBFS",
"users": [ { "auth_str": "$PASSWORD" } ],
"tls": { "enabled": true, "certificate_path": "/etc/hysteria/hysteria.crt", "key_path": "/etc/hysteria/hysteria.key" }
}
],
"outbounds": [
{ "type": "socks", "tag": "warp-proxy", "server": "127.0.0.1", "server_port": 40000 },
{ "type": "direct", "tag": "direct" },
{ "type": "block", "tag": "block" }
],
"route": {
"rules": [
{
"inbound": "hy1-inbound",
"network": "udp",
"domain_suffix": [ "doubleclick.net", "googlesyndication.com", "googleadservices.com", "admob.com", "google-analytics.com", "app-measurement.com", "adservice.google.com", "g.doubleclick.net", "google.com", "pagead2.googlesyndication.com", "tpc.googlesyndication.com", "googlevideo.com", "gvt1.com", "gvt2.com", "gvt3.com", "ytimg.com", "youtube.com", "gstatic.com", "googleusercontent.com", "ggpht.com", "play.google.com", "firebaseio.com", "firebase.googleapis.com", "crashlytics.com", "fundingchoicesmessages.google.com", "imasdk.googleapis.com", "googleanalytics.com", "analytics.google.com", "fcm.googleapis.com", "mtalk.google.com", "firebaseinstallations.googleapis.com", "firebaselogging.googleapis.com", "firebaselogging-pa.googleapis.com", "firebaseremoteconfig.googleapis.com", "googleadapis.com", "accounts.google.com", "play.googleapis.com", "android.apis.google.com", "adsense.com", "1e100.net" ],
"outbound": "block"
},
{
"inbound": "hy1-inbound",
"domain_suffix": [ "doubleclick.net", "googlesyndication.com", "googleadservices.com", "admob.com", "google-analytics.com", "app-measurement.com", "adservice.google.com", "g.doubleclick.net", "google.com", "pagead2.googlesyndication.com", "tpc.googlesyndication.com", "googlevideo.com", "gvt1.com", "gvt2.com", "gvt3.com", "ytimg.com", "youtube.com", "gstatic.com", "googleusercontent.com", "ggpht.com", "play.google.com", "firebaseio.com", "firebase.googleapis.com", "crashlytics.com", "fundingchoicesmessages.google.com", "imasdk.googleapis.com", "googleanalytics.com", "analytics.google.com", "fcm.googleapis.com", "mtalk.google.com", "firebaseinstallations.googleapis.com", "firebaselogging.googleapis.com", "firebaselogging-pa.googleapis.com", "firebaseremoteconfig.googleapis.com", "googleadapis.com", "accounts.google.com", "play.googleapis.com", "android.apis.google.com", "adsense.com", "1e100.net" ],
"outbound": "warp-proxy"
},
{ "inbound": "hy1-inbound", "outbound": "direct" }
],
"auto_detect_interface": true
}
}
EOF
chmod 755 /etc/hysteria/config.json /etc/hysteria/hysteria.crt /etc/hysteria/hysteria.key > /dev/null 2>&1
echo "$PASSWORD $(date -d "+365 days" +"%Y-%m-%d")" > /etc/hysteria/users.txt
cat > /etc/systemd/system/hysteria-server.service <<EOF
[Unit]
Description=Sing-Box Hysteria v1 Core
After=network.target
[Service]
User=root
ExecStart=/usr/bin/sing-box run -c /etc/hysteria/config.json
Restart=on-failure
LimitNOFILE=1048576
[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload > /dev/null 2>&1; systemctl enable hysteria-server.service > /dev/null 2>&1; systemctl start hysteria-server.service > /dev/null 2>&1
IFACE="$(ip -4 route ls|grep default|grep -Po '(?<=dev )(\S+)'|head -1)"
cat > /etc/systemd/system/hysteria-nat.service <<EOF
[Unit]
Description=Restore Hysteria UDP NAT rules
After=network-online.target
Wants=network-online.target
Before=hysteria-server.service
[Service]
Type=oneshot
ExecStart=/bin/bash -c 'IFACE=\$(ip -4 route ls|grep default|grep -Po "(?<=dev )(\\\\S+)"|head -1); [ -n "\$IFACE" ] && (iptables -t nat -C PREROUTING -i "\$IFACE" -p udp --dport 20000:50000 -j DNAT --to-destination :$HYST_PORT 2>/dev/null || iptables -t nat -A PREROUTING -i "\$IFACE" -p udp --dport 20000:50000 -j DNAT --to-destination :$HYST_PORT)'
ExecStart=/bin/bash -c 'iptables -C INPUT -p udp --dport $HYST_PORT -j ACCEPT 2>/dev/null || iptables -I INPUT -p udp --dport $HYST_PORT -j ACCEPT'
RemainAfterExit=yes
[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload > /dev/null 2>&1; systemctl enable hysteria-nat.service > /dev/null 2>&1; systemctl start hysteria-nat.service > /dev/null 2>&1
HYSTERIA2_VER="app/v2.9.3"
case "$(uname -m)" in
x86_64|amd64) HYSTERIA2_ASSET="hysteria-linux-amd64" ;;
i386|i486|i586|i686) HYSTERIA2_ASSET="hysteria-linux-386" ;;
aarch64|arm64) HYSTERIA2_ASSET="hysteria-linux-arm64" ;;
armv7l|armv7*) HYSTERIA2_ASSET="hysteria-linux-arm" ;;
*) echo "Unsupported Hysteria 2 architecture: $(uname -m)"; exit 1 ;;
esac
HYSTERIA2_RELEASE_URL="https://github.com/apernet/hysteria/releases/download/${HYSTERIA2_VER}"
fase "Hysteria 2 Core"
hyst2_tmp=$(mktemp -d /tmp/hysteria2-install.XXXXXX) || exit 1
HYST2_CACHE="${HYSTERIA2_VER//\//-}"
descargar_hysteria2() {
usar_cache "hysteria2-${HYST2_CACHE}-${HYSTERIA2_ASSET}" "$hyst2_tmp/$HYSTERIA2_ASSET" \
"$HYSTERIA2_RELEASE_URL/$HYSTERIA2_ASSET" || return 1
usar_cache "hysteria2-${HYST2_CACHE}-hashes.txt" "$hyst2_tmp/hashes.txt" \
"$HYSTERIA2_RELEASE_URL/hashes.txt" || return 1
[ -s "$hyst2_tmp/$HYSTERIA2_ASSET" ] && [ -s "$hyst2_tmp/hashes.txt" ]
}
esperar_descargas
if ! descargar_hysteria2; then
rm -rf "$hyst2_tmp"
ui_error "${RED}Hysteria 2 download failed.${NC}"
exit 1
fi
hyst2_expected=$(awk -v asset="$HYSTERIA2_ASSET" '$2 == asset || $2 == "build/" asset || $2 == "*" asset {print tolower($1); exit}' "$hyst2_tmp/hashes.txt")
hyst2_actual=$(sha256sum "$hyst2_tmp/$HYSTERIA2_ASSET" | awk '{print tolower($1)}')
if [ -z "$hyst2_expected" ] || [ "$hyst2_actual" != "$hyst2_expected" ]; then
rm -f "$CACHE_DESCARGAS/hysteria2-${HYST2_CACHE}-${HYSTERIA2_ASSET}" "$CACHE_DESCARGAS/hysteria2-${HYST2_CACHE}-hashes.txt" 2>/dev/null
if descargar_hysteria2; then
hyst2_expected=$(awk -v asset="$HYSTERIA2_ASSET" '$2 == asset || $2 == "build/" asset || $2 == "*" asset {print tolower($1); exit}' "$hyst2_tmp/hashes.txt")
hyst2_actual=$(sha256sum "$hyst2_tmp/$HYSTERIA2_ASSET" | awk '{print tolower($1)}')
fi
fi
if [ -z "$hyst2_expected" ] || [ "$hyst2_actual" != "$hyst2_expected" ]; then
rm -rf "$hyst2_tmp"
ui_error "${RED}Hysteria 2 SHA-256 verification failed.${NC}"
exit 1
fi
install -m 755 "$hyst2_tmp/$HYSTERIA2_ASSET" /usr/local/bin/hysteria2 > /dev/null 2>&1
rm -rf "$hyst2_tmp" > /dev/null 2>&1
mkdir -p /etc/hysteria2 > /dev/null 2>&1
mkdir -p /usr/local/libexec > /dev/null 2>&1
cat <<'EOF_HYST2_AUTH' > /usr/local/libexec/hysteria2-auth
user_db="/etc/hysteria2/users.txt"
auth="$2"
[ -n "$auth" ] && [ -r "$user_db" ] || exit 1
awk -v token="$auth" '$2 == token {print $1; found=1; exit} END {exit !found}' "$user_db"
EOF_HYST2_AUTH
chmod 700 /usr/local/libexec/hysteria2-auth > /dev/null 2>&1
HYST2_INITIAL_TOKEN=$(cat /proc/sys/kernel/random/uuid)
jq -n \
--arg listen ":$HYST2_PORT" \
--arg cert "/etc/xray/xray.crt" \
--arg key "/etc/xray/xray.key" \
--arg obfs "$OBFS" '
{
listen: $listen,
tls: {cert: $cert, key: $key},
auth: {type: "command", command: "/usr/local/libexec/hysteria2-auth"},
obfs: {type: "salamander", salamander: {password: $obfs}},
masquerade: {
type: "proxy",
proxy: {url: "https://www.microsoft.com/", rewriteHost: true}
}
}
' > /etc/hysteria2/config.json
chmod 600 /etc/hysteria2/config.json > /dev/null 2>&1
printf 'default %s %s\n' "$HYST2_INITIAL_TOKEN" "$(date -d '+365 days' +%Y-%m-%d)" > /etc/hysteria2/users.txt
chmod 600 /etc/hysteria2/users.txt > /dev/null 2>&1
cat <<'EOF_HYST2_SERVICE' > /etc/systemd/system/hysteria2-server.service
[Unit]
Description=Official Hysteria 2 Server
After=network-online.target
Wants=network-online.target
[Service]
Type=simple
User=root
ExecStart=/usr/local/bin/hysteria2 server --config /etc/hysteria2/config.json
Restart=on-failure
RestartSec=2s
LimitNOFILE=1048576
NoNewPrivileges=true
PrivateTmp=true
ProtectHome=true
ProtectSystem=full
ReadOnlyPaths=/etc/xray/xray.crt /etc/xray/xray.key
ReadWritePaths=/etc/hysteria2
[Install]
WantedBy=multi-user.target
EOF_HYST2_SERVICE
iptables -C INPUT -p udp --dport "$HYST2_PORT" -j ACCEPT 2>/dev/null || iptables -I INPUT -p udp --dport "$HYST2_PORT" -j ACCEPT > /dev/null 2>&1
netfilter-persistent save >/dev/null 2>&1 || true
systemctl daemon-reload > /dev/null 2>&1
systemctl enable hysteria2-server.service > /dev/null 2>&1
if ! systemctl restart hysteria2-server.service > /dev/null 2>&1; then
journalctl -u hysteria2-server -n 50 --no-pager
echo -e "${RED}Hysteria 2 failed to start.${NC}"
exit 1
fi
fase "Arranque persistente y reglas NAT"
cat <<'tomtunnelz' > /etc/tomtunnel-startup
ln -fs /usr/share/zoneinfo/MyTimeZone /etc/localtime
export DEBIAN_FRONTEND=noninteractive
echo 1 > /proc/sys/net/ipv6/conf/all/disable_ipv6
echo "nameserver DNS1" > /etc/resolv.conf; echo "nameserver DNS2" >> /etc/resolv.conf
mkdir -p /var/run/sslh; touch /var/run/sslh/sslh.pid; chmod 777 /var/run/sslh/sslh.pid
iptables -C INPUT -p udp --dport 53 -j ACCEPT 2>/dev/null || iptables -I INPUT -p udp --dport 53 -j ACCEPT
iptables -t nat -C PREROUTING -p udp --dport 53 -j ACCEPT 2>/dev/null || iptables -t nat -I PREROUTING 1 -p udp --dport 53 -j ACCEPT
iptables -t nat -C PREROUTING -p udp --dport 36713 -j ACCEPT 2>/dev/null || iptables -t nat -I PREROUTING 1 -p udp --dport 36713 -j ACCEPT
iptables -t nat -C PREROUTING -p udp --dport 443 -j ACCEPT 2>/dev/null || iptables -t nat -I PREROUTING 1 -p udp --dport 443 -j ACCEPT
IFACE=$(ip -4 route ls|grep default|grep -Po '(?<=dev )(\S+)'|head -1)
iptables -t nat -C PREROUTING -i "$IFACE" -p udp --dport 20000:50000 -j DNAT --to-destination :36712 2>/dev/null || iptables -t nat -A PREROUTING -i "$IFACE" -p udp --dport 20000:50000 -j DNAT --to-destination :36712
tomtunnelz
sed -i "s|MyTimeZone|$MyVPS_Time|g" /etc/tomtunnel-startup > /dev/null 2>&1
sed -i "s|DNS1|$Dns_1|g" /etc/tomtunnel-startup > /dev/null 2>&1
sed -i "s|DNS2|$Dns_2|g" /etc/tomtunnel-startup > /dev/null 2>&1
cat <<'tomtunnelx' > /etc/systemd/system/tomtunnel-startup.service
[Unit]
Description=Custom startup script
ConditionPathExists=/etc/tomtunnel-startup
Before=sslh.service stunnel4.service hysteria2-server.service xray.service
[Service]
Type=oneshot
ExecStart=/etc/tomtunnel-startup
RemainAfterExit=true
[Install]
WantedBy=multi-user.target
tomtunnelx
chmod +x /etc/tomtunnel-startup > /dev/null 2>&1; systemctl enable tomtunnel-startup > /dev/null 2>&1
instalar_udp() {
if [ "$(getconf LONG_BIT)" = "64" ]; then
usar_cache "badvpn-udpgw" /usr/bin/badvpn-udpgw "https://www.dropbox.com/s/jo6qznzwbsf1xhi/badvpn-udpgw64"
else
usar_cache "badvpn-udpgw" /usr/bin/badvpn-udpgw "https://www.dropbox.com/s/8gemt9c6k1fph26/badvpn-udpgw"
fi
chmod +x /usr/bin/badvpn-udpgw > /dev/null 2>&1
cat <<'tomtunnelb' > /etc/systemd/system/badvpn.service
[Unit]
Description=badvpn tun2socks service
After=network.target
[Service]
Type=simple
ExecStart=/usr/bin/badvpn-udpgw --loglevel none --listen-addr 127.0.0.1:7300 --max-clients 1000 --max-connections-for-client 10
[Install]
WantedBy=multi-user.target
tomtunnelb
systemctl enable badvpn > /dev/null 2>&1; systemctl start badvpn > /dev/null 2>&1
mkdir -p /root/udp > /dev/null 2>&1
ARCH=$(uname -m)
case $ARCH in
x86_64)
URL="https://raw.githubusercontent.com/mahpud896/UDP-Custom/main/bin/udp-custom-linux-amd64"
;;
aarch64)
URL="https://raw.githubusercontent.com/powermx/udp-custom-arm64/main/udp-custom-linux-arm64"
;;
armv7l|armv6l)
echo -e "${YELLOW}Arquitectura ARM32 no soportada oficialmente, omitiendo...${NC}"
URL=""
exit 1
;;
*)
echo -e "${RED}Unsupported architecture: $ARCH${NC}"
URL=""
exit 1
;;
esac
if [ -n "$URL" ]; then
usar_cache "udp-custom-${ARCH}" /root/udp/udp-custom "$URL" || true
if [ -s /root/udp/udp-custom ]; then
chmod +x /root/udp/udp-custom 2>/dev/null || true
echo -e "${GREEN}✓ UDP-Custom downloaded for ${ARCH}${NC}"
else
echo -e "${RED}✗ UDP-Custom download failed${NC}"
exit 1
fi
fi
usar_cache "udp-custom-config.json" /root/udp/config.json "https://raw.githubusercontent.com/mahpud896/UDP-Custom/main/config/config.json" || true
sed -i "s/\":36712\"/\":36717\"/g" /root/udp/config.json 2>/dev/null || true
chmod 644 /root/udp/config.json 2>/dev/null || true
cat > /etc/systemd/system/udp-custom.service <<EOF
[Unit]
Description=UDP Custom Proxy
After=network.target
[Service]
Type=simple
User=root
WorkingDirectory=/root/udp
ExecStart=/root/udp/udp-custom server -c /root/udp/config.json
Restart=always
RestartSec=2s
LimitNOFILE=1048576
[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload > /dev/null 2>&1; systemctl enable udp-custom > /dev/null 2>&1; systemctl start udp-custom 2>/dev/null || true
}
fase "BadVPN, UDP Custom y ZiVPN"
esperar_descargas
step "Instalando UDP Custom..." instalar_udp
instalar_zivpn_bin() {
mkdir -p /etc/zivpn > /dev/null 2>&1
ARCH=$(uname -m)
case $ARCH in
x86_64)  SUFFIX="amd64" ;;
aarch64) SUFFIX="arm64" ;;
armv7l|armv6l) SUFFIX="arm" ;;
*)       SUFFIX=""; echo -e "${RED}Unsupported architecture: $ARCH${NC}" ;;
esac
if [ -n "$SUFFIX" ]; then
usar_cache "zivpn-1.4.9-${SUFFIX}" /usr/local/bin/zivpn "https://github.com/zahidbd2/udp-zivpn/releases/download/udp-zivpn_1.4.9/udp-zivpn-linux-${SUFFIX}" || true
chmod +x /usr/local/bin/zivpn 2>/dev/null || true
if [ -s /usr/local/bin/zivpn ]; then
echo -e "${GREEN}✓ ZiVPN installed for ${ARCH}${NC}"
else
echo -e "${RED}✗ ZiVPN download failed${NC}"
exit 1
fi
fi
cp /etc/hysteria/hysteria.crt /etc/zivpn/zivpn.crt 2>/dev/null || true
cp /etc/hysteria/hysteria.key /etc/zivpn/zivpn.key 2>/dev/null || true
chmod 644 /etc/zivpn/zivpn.crt /etc/zivpn/zivpn.key 2>/dev/null || true
cat > /etc/zivpn/config.json <<EOF
{
"listen": ":5667",
"cert": "/etc/zivpn/zivpn.crt",
"key": "/etc/zivpn/zivpn.key",
"obfs": "zivpn",
"auth": {
"mode": "passwords",
"config": ["$PASSWORD"]
}
}
EOF
chmod 644 /etc/zivpn/config.json > /dev/null 2>&1
echo "$PASSWORD $(date -d "+365 days" +"%Y-%m-%d") active" > /etc/zivpn/users.txt
cat > /etc/systemd/system/zivpn.service <<EOF
[Unit]
Description=zivpn VPN Server
After=network.target
[Service]
Type=simple
User=root
WorkingDirectory=/etc/zivpn
ExecStart=/usr/local/bin/zivpn server -c /etc/zivpn/config.json
Restart=always
RestartSec=3
Environment=ZIVPN_LOG_LEVEL=info
CapabilityBoundingSet=CAP_NET_ADMIN CAP_NET_BIND_SERVICE CAP_NET_RAW
AmbientCapabilities=CAP_NET_ADMIN CAP_NET_BIND_SERVICE CAP_NET_RAW
NoNewPrivileges=true
LimitNOFILE=1048576
[Install]
WantedBy=multi-user.target
EOF
cat > /etc/systemd/system/zivpn-nat.service <<EOF
[Unit]
Description=Restore ZiVPN UDP NAT rules
After=network-online.target
Wants=network-online.target
Before=zivpn.service
[Service]
Type=oneshot
ExecStart=/bin/bash -c 'IFACE=\$(ip -4 route ls|grep default|grep -Po "(?<=dev )(\\\\S+)"|head -1); [ -n "\$IFACE" ] && (iptables -t nat -C PREROUTING -i "\$IFACE" -p udp --dport 6000:19999 -j DNAT --to-destination :5667 2>/dev/null || iptables -t nat -A PREROUTING -i "\$IFACE" -p udp --dport 6000:19999 -j DNAT --to-destination :5667)'
ExecStart=/bin/bash -c 'iptables -C INPUT -p udp --dport 5667 -j ACCEPT 2>/dev/null || iptables -I INPUT -p udp --dport 5667 -j ACCEPT'
RemainAfterExit=yes
[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload > /dev/null 2>&1; systemctl enable zivpn.service > /dev/null 2>&1; systemctl start zivpn.service 2>/dev/null || true
systemctl enable zivpn-nat.service > /dev/null 2>&1; systemctl start zivpn-nat.service 2>/dev/null || true
}
step "Instalando ZiVPN..." instalar_zivpn_bin
IFACE="$(ip -4 route ls|grep default|grep -Po '(?<=dev )(\S+)'|head -1)"
vnstat -u -i "$IFACE" 2>/dev/null || true
systemctl enable vnstat > /dev/null 2>&1
systemctl restart vnstat > /dev/null 2>&1
fase "Administration menu"
mkdir -p /usr/local/bin > /dev/null 2>&1
sed -i '/# TOMTUNNEL_MENU_AUTOSTART_START/,/# TOMTUNNEL_MENU_AUTOSTART_END/d' ~/.bashrc 2>/dev/null || true
cat >> ~/.bashrc <<'EOF_BASHRC_AUTOSTART'
if [[ $- == *i* ]] && [ -z "$TOMTUNNEL_MENU_SHOWN" ]; then
export TOMTUNNEL_MENU_SHOWN=1
menu
fi
EOF_BASHRC_AUTOSTART
cat > /usr/local/bin/menu <<'EOF_MENU'
if [ -f /etc/xray/cert_type ] && grep -q "letsencrypt" /etc/xray/cert_type; then
XRAY_INSECURE="0"
else
XRAY_INSECURE="1"
fi
if [ "$XRAY_INSECURE" = "1" ]; then
INSECURE_PARAM="&allowInsecure=1"
else
INSECURE_PARAM=""
fi
RED='\033[38;5;203m'
GREEN='\033[38;5;84m'
YELLOW='\033[38;5;221m'
BLUE='\033[38;5;39m'
CYAN='\033[38;5;51m'
MAGENTA='\033[38;5;177m'
WHITE='\033[38;5;255m'
NC='\033[0m'
BOLD='\033[1m'
DIM='\033[2m'
BG_TITLE='\033[48;5;24m\033[97m\033[1m'
BG_SEL='\033[48;5;23m\033[38;5;122m\033[1m'
ACC='\033[38;5;44m'
ACC2='\033[38;5;81m'
ACC3='\033[38;5;117m'
VIOLETA='\033[38;5;141m'
ROSA='\033[38;5;212m'
NARANJA='\033[38;5;215m'
GRIS='\033[38;5;245m'
GRIS2='\033[38;5;240m'
OKC='\033[38;5;84m'
M_ANCHO=63
M_LD="$(printf '━%.0s' $(seq 1 $M_ANCHO))"
M_LS="$(printf '━%.0s' $(seq 1 $M_ANCHO))"
LOCALE_UTF8=0
case "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" in
*UTF-8*|*utf-8*|*UTF8*|*utf8*) LOCALE_UTF8=1 ;;
esac
if [ "$LOCALE_UTF8" -eq 0 ] && locale -a 2>/dev/null | grep -qi '^C\.utf-\?8$'; then
export LC_ALL=C.UTF-8
LOCALE_UTF8=1
fi
m_plano() { printf '%b' "$1" | sed -e 's/\x1b\[[0-9;]*m//g'; }
m_vis() {
local t; t="$(m_plano "$1")"
if [ "$LOCALE_UTF8" -eq 1 ]; then
printf '%s' "${#t}"
else
printf '%s' "$(printf '%s' "$t" | LC_ALL=C tr -d '\200-\277' | LC_ALL=C wc -c | tr -d ' ')"
fi
}
m_pad() {
local t="$1" a="$2" v r
v=$(m_vis "$t"); r=$(( a - v )); [ "$r" -lt 0 ] && r=0
printf '%s%*s' "$t" "$r" ""
}
m_top()   { printf "${ACC}┏%s┓${NC}\n" "$M_LD"; }
m_sep()   { printf "${ACC}┣%s┫${NC}\n" "$M_LS"; }
m_bot()   { printf "${ACC}┗%s┛${NC}\n" "$M_LD"; }
m_div()   { printf "${ACC}%s${NC}\n" "$M_LS"; }
m_fila() {
local t="$1" v r
v=$(m_vis "$t"); r=$(( M_ANCHO - 2 - v )); [ "$r" -lt 0 ] && r=0
printf "${ACC}║${NC} %b%*s ${ACC}║${NC}\n" "$t" "$r" ""
}
m_titulo() {
local t="$1" v i d
v=$(m_vis "$t"); i=$(( (M_ANCHO - v) / 2 )); [ "$i" -lt 0 ] && i=0
d=$(( M_ANCHO - v - i )); [ "$d" -lt 0 ] && d=0
printf "${ACC}║${NC}%*s%b%*s${ACC}║${NC}\n" "$i" "" "$t" "$d" ""
}
m_encabezado() { m_top; m_titulo "$1"; m_bot; }
m_opcion()  { m_fila "${GRIS2}[${NC}${ACC2}${BOLD}$1${NC}${GRIS2}]${NC} ${WHITE}$2${NC}"; }
m_opcion2() {
printf "${ACC}║${NC} ${GRIS2}[${NC}${ACC2}${BOLD}%s${NC}${GRIS2}]${NC} ${WHITE}%s${NC} ${GRIS2}│${NC} ${GRIS2}[${NC}${ACC2}${BOLD}%s${NC}${GRIS2}]${NC} ${WHITE}%s${NC} ${ACC}║${NC}\n" \
"$1" "$(m_pad "$2" 24)" "$3" "$(m_pad "$4" 24)"
}
m_par() {
printf "${ACC}║${NC}  ${GRIS}%s${NC}${OKC}%s${NC}${ACC}│${NC}  ${GRIS}%s${NC}${OKC}%s${NC}${ACC}║${NC}\n" \
"$(m_pad "$1" 12)" "$(m_pad "$2" 17)" "$(m_pad "$3" 12)" "$(m_pad "$4" 17)"
}
DOMAIN=$(cat /etc/tomtunnel/domain.txt 2>/dev/null || curl -4 -s --max-time 2 ipv4.icanhazip.com)

# ============================================
# TOM_TUNNEL Quota Management System
# ============================================
QUOTA_DB="/etc/tomtunnel/quotas.json"
mkdir -p /etc/tomtunnel
[ -f "$QUOTA_DB" ] || echo '{}' > "$QUOTA_DB"
chmod 600 "$QUOTA_DB"

set_quota() {
    local user="$1" proto="$2" quota_gb="$3"
    local quota_bytes=0
    [ "$quota_gb" -gt 0 ] && quota_bytes=$((quota_gb * 1073741824))
    jq --arg u "$user" --arg p "$proto" --argjson q "$quota_bytes" --argjson g "$quota_gb" \
       '.[$u] = {protocol: $p, quota_bytes: $q, quota_gb: $g, used_bytes: 0, suspended: false, created: (now|todate)}' \
       "$QUOTA_DB" > /tmp/q.json && mv /tmp/q.json "$QUOTA_DB"
}

get_quota_info() {
    local user="$1"
    jq -r --arg u "$user" '.[$u] // empty | "\(.quota_gb) \(.used_bytes) \(.suspended)"' "$QUOTA_DB" 2>/dev/null
}

display_quota() {
    local user="$1"
    local info quota_gb used_bytes suspended remaining pct
    info=$(get_quota_info "$user")
    if [ -z "$info" ]; then
        echo -e " ${GRIS}Quota:${NC} ${YELLOW}Unlimited${NC}"
        return
    fi
    read -r quota_gb used_bytes suspended <<< "$info"
    if [ "$quota_gb" -eq 0 ]; then
        echo -e " ${GRIS}Quota:${NC} ${YELLOW}Unlimited${NC}"
        return
    fi
    local used_gb=$(echo "scale=2; $used_bytes / 1073741824" | bc 2>/dev/null || echo "0")
    local rem_bytes=$(( ${quota_gb} * 1073741824 - used_bytes ))
    [ "$rem_bytes" -lt 0 ] && rem_bytes=0
    local rem_gb=$(echo "scale=2; $rem_bytes / 1073741824" | bc 2>/dev/null || echo "0")
    pct=$(echo "scale=1; $used_bytes * 100 / (${quota_gb} * 1073741824)" | bc 2>/dev/null || echo "0")
    echo -e " ${GRIS}Quota Total:${NC} ${WHITE}${quota_gb} GB${NC}"
    echo -e " ${GRIS}Used:${NC} ${YELLOW}${used_gb} GB${NC} (${pct}%)"
    echo -e " ${GRIS}Remaining:${NC} ${GREEN}${rem_gb} GB${NC}"
    [ "$suspended" = "true" ] && echo -e " ${RED}STATUS: SUSPENDED (Quota Exceeded)${NC}"
}

# Simple traffic updater (called periodically or on demand)
update_xray_stats() {
    # Placeholder: in production, query Xray Stats API
    # Example: xray api statsquery --server=127.0.0.1:10085
    true
}

check_quotas() {
    # Suspend accounts that exceeded quota
    local users
    users=$(jq -r 'keys[]' "$QUOTA_DB" 2>/dev/null)
    for user in $users; do
        local info quota_gb used suspended
        info=$(get_quota_info "$user")
        [ -z "$info" ] && continue
        read -r quota_gb used suspended <<< "$info"
        [ "$quota_gb" -eq 0 ] && continue
        local limit=$((quota_gb * 1073741824))
        if [ "$used" -ge "$limit" ] && [ "$suspended" != "true" ]; then
            jq --arg u "$user" '.[$u].suspended = true' "$QUOTA_DB" > /tmp/q.json && mv /tmp/q.json "$QUOTA_DB"
            # Disable account (implementation depends on protocol)
            echo "Account $user suspended for quota" >> /var/log/tomtunnel-quota.log
        fi
    done
}

HYST_CONFIG="/etc/hysteria/config.json"
HYST_USER_DB="/etc/hysteria/users.txt"
touch "$HYST_USER_DB" 2>/dev/null || true
HYST2_CONFIG="/etc/hysteria2/config.json"
HYST2_USER_DB="/etc/hysteria2/users.txt"
HYST2_PORT="${HYST2_PORT:-36713}"
touch "$HYST2_USER_DB" 2>/dev/null || true
ZIVPN_CONFIG="/etc/zivpn/config.json"
ZIVPN_USER_DB="/etc/zivpn/users.txt"
SSH_LIMIT_DB="/etc/tomtunnel/ssh_limits.txt"
mkdir -p /etc/tomtunnel 2>/dev/null || true
touch "$SSH_LIMIT_DB" 2>/dev/null || true
TOKEN_PASS_DB="/etc/tomtunnel/token_password.txt"
TOKEN_USERS_DB="/etc/tomtunnel/token_users.txt"
touch "$TOKEN_USERS_DB" 2>/dev/null || true
server_ip() { curl -4 -s --max-time 2 ipv4.icanhazip.com 2>/dev/null || hostname -I | awk '{print $1}'; }
cpu_count() { nproc 2>/dev/null || echo "1"; }
mem_stats() { free -h 2>/dev/null | awk '/Mem:/ {print $2 "|" $7 "|" $3}'; }
ram_percent() { free 2>/dev/null | awk '/Mem:/ { if ($2>0) printf "%.1f%%", ($3/$2)*100; else print "0.0%" }'; }
cpu_percent() { top -bn1 2>/dev/null | awk -F',' '/Cpu\(s\)/ { gsub("%us","",$1); gsub(" ","",$1); split($1,a,":"); if (a[2] == "") print "0.0%"; else printf "%.1f%%", a[2]+0 }'; }
buffer_mem() { free -m 2>/dev/null | awk '/Mem:/ {print $6 "M"}'; }
server_status() {
local ok=0
for s in ssh stunnel4 squid nginx server-sldns hysteria-server hysteria2-server ws-proxy@10080 xray; do
systemctl is-active --quiet "$s" 2>/dev/null && ok=$((ok+1))
done
[ "$ok" -ge 4 ] && echo -e "${GREEN}ONLINE${NC}" || echo -e "${RED}ISSUES DETECTED${NC}"
}
pause_return() { echo -e "\n  ${GRIS2}────────────────────────────────────────${NC}"; echo -e "  ${ACC2}↵${NC} ${GRIS}Press ENTER to return...${NC}"; read -r _; }
add_zivpn() {
clear
m_encabezado "${BOLD}CREATE ZIVPN USER${NC}"
echo -e -n " ${WHITE}Enter password:${NC} "; read -r new_pass
if grep -qw "^$new_pass" "$ZIVPN_USER_DB" 2>/dev/null; then
echo -e "\n${RED}Error: Password already exists!${NC}"
pause_return; return
fi
echo -e -n " ${WHITE}Validity (Days):${NC} "; read -r days
echo -e -n " ${WHITE}Quota (GB, 0=unlimited):${NC} "; read -r quota_gb
[[ "$quota_gb" =~ ^[0-9]+$ ]] || quota_gb=0
set_quota "$user" "hysteria2" "$quota_gb"
if ! [[ "$days" =~ ^[0-9]+$ ]]; then echo -e "${RED}Invalid number.${NC}"; pause_return; return; fi
exp_date=$(date -d "+${days} days" +"%Y-%m-%d")
jq ".auth.config += [\"$new_pass\"]" "$ZIVPN_CONFIG" > /tmp/z.json && mv /tmp/z.json "$ZIVPN_CONFIG"
echo "$new_pass $exp_date active" >> "$ZIVPN_USER_DB"
systemctl restart zivpn.service
OBFS_VAL=$(jq -r '.obfs' "$ZIVPN_CONFIG" 2>/dev/null || echo "zivpn")
echo -e "\n${GREEN}✓ User created successfully!${NC}"
m_div
echo -e " ${BOLD}IP:${NC}          ${YELLOW}$(server_ip)${NC}"
echo -e " ${BOLD}Domain:${NC}      ${YELLOW}${DOMAIN:-$(server_ip)}${NC}"
echo -e " ${BOLD}Port range:${NC}  ${YELLOW}6000-19999${NC}"
echo -e " ${BOLD}User (Password):${NC} ${YELLOW}${new_pass}${NC}"
echo -e " ${BOLD}Obfuscation (obfs):${NC} ${YELLOW}${OBFS_VAL}${NC}"
echo -e " ${BOLD}Expiration date:${NC} ${YELLOW}${exp_date}${NC}"
m_div
pause_return
}
del_zivpn() {
clear
echo -e "${RED}══════════════════════════════════════════════════════════════${NC}"
echo -e "                 ${BOLD}DELETE USER ZIVPN${NC}"
echo -e "${RED}══════════════════════════════════════════════════════════════${NC}"
if [ ! -s "$ZIVPN_USER_DB" ]; then echo -e "${YELLOW}No Users Found.${NC}"; pause_return; return; fi
cat -n "$ZIVPN_USER_DB" | awk '{printf "  \033[38;5;240m[\033[38;5;81m%s\033[38;5;240m]\033[0m \033[38;5;245mUser\033[0m \033[38;5;255m%-18s\033[0m \033[38;5;245mExp\033[0m \033[38;5;221m%-12s\033[0m \033[38;5;245mEstado\033[0m \033[38;5;84m%s\033[0m\n", $1, $2, $3, ($4==""?"active":$4)}'
echo ""
echo -e -n " ${WHITE}Enter the user ID to delete:${NC} "; read -r del_id
if ! [[ "$del_id" =~ ^[0-9]+$ ]]; then echo -e "${RED}Invalid ID.${NC}"; pause_return; return; fi
del_pass=$(sed -n "${del_id}p" "$ZIVPN_USER_DB" | awk '{print $1}')
if [ -z "$del_pass" ]; then echo -e "${RED}ID not found.${NC}"; pause_return; return; fi
jq --arg p "$del_pass" '.auth.config |= map(select(. != $p))' "$ZIVPN_CONFIG" > /tmp/z.json && mv /tmp/z.json "$ZIVPN_CONFIG"
sed -i "${del_id}d" "$ZIVPN_USER_DB"
systemctl restart zivpn.service
echo -e "\n${GREEN}✓ User '$del_pass' deleted successfully!${NC}"
pause_return
}
activar_zivpn() {
clear
m_encabezado "${BOLD}ACTIVATE ZIVPN USER${NC}"
if [ ! -s "$ZIVPN_USER_DB" ]; then echo -e "${YELLOW}No Users Found.${NC}"; pause_return; return; fi
cat -n "$ZIVPN_USER_DB" | awk '{printf "  \033[38;5;240m[\033[38;5;81m%s\033[38;5;240m]\033[0m \033[38;5;245mUser\033[0m \033[38;5;255m%-18s\033[0m \033[38;5;245mExp\033[0m \033[38;5;221m%-12s\033[0m \033[38;5;245mEstado\033[0m \033[38;5;84m%s\033[0m\n", $1, $2, $3, ($4==""?"active":$4)}'
echo ""
echo -e -n " ${WHITE}Enter the user ID to activate:${NC} "; read -r act_id
if ! [[ "$act_id" =~ ^[0-9]+$ ]]; then echo -e "${RED}Invalid ID.${NC}"; pause_return; return; fi
act_pass=$(sed -n "${act_id}p" "$ZIVPN_USER_DB" | awk '{print $1}')
act_exp=$(sed -n "${act_id}p" "$ZIVPN_USER_DB" | awk '{print $2}')
if [ -z "$act_pass" ]; then echo -e "${RED}ID not found.${NC}"; pause_return; return; fi
today=$(date +%Y-%m-%d)
if [ "$act_exp" \< "$today" ]; then
echo -e "\n${RED}✗ Cannot activate: the account has already expired (${act_exp}). Extend it first.${NC}"
pause_return; return
fi
jq --arg p "$act_pass" '.auth.config |= ((. + [$p]) | unique)' "$ZIVPN_CONFIG" > /tmp/z.json && mv /tmp/z.json "$ZIVPN_CONFIG"
awk -v id="$act_id" 'BEGIN{OFS=" "} NR==id{$3="active"} {print}' "$ZIVPN_USER_DB" > /tmp/zdb.$$ && mv /tmp/zdb.$$ "$ZIVPN_USER_DB"
systemctl restart zivpn.service
echo -e "\n${GREEN}✓ User '$act_pass' activated.${NC}"
pause_return
}
desactivar_zivpn() {
clear
m_encabezado "${BOLD}DEACTIVATE ZIVPN USER${NC}"
if [ ! -s "$ZIVPN_USER_DB" ]; then echo -e "${YELLOW}No Users Found.${NC}"; pause_return; return; fi
cat -n "$ZIVPN_USER_DB" | awk '{printf "  \033[38;5;240m[\033[38;5;81m%s\033[38;5;240m]\033[0m \033[38;5;245mUser\033[0m \033[38;5;255m%-18s\033[0m \033[38;5;245mExp\033[0m \033[38;5;221m%-12s\033[0m \033[38;5;245mEstado\033[0m \033[38;5;84m%s\033[0m\n", $1, $2, $3, ($4==""?"active":$4)}'
echo ""
echo -e -n " ${WHITE}Enter the user ID to deactivate:${NC} "; read -r deact_id
if ! [[ "$deact_id" =~ ^[0-9]+$ ]]; then echo -e "${RED}Invalid ID.${NC}"; pause_return; return; fi
deact_pass=$(sed -n "${deact_id}p" "$ZIVPN_USER_DB" | awk '{print $1}')
if [ -z "$deact_pass" ]; then echo -e "${RED}ID not found.${NC}"; pause_return; return; fi
jq --arg p "$deact_pass" '.auth.config |= map(select(. != $p))' "$ZIVPN_CONFIG" > /tmp/z.json && mv /tmp/z.json "$ZIVPN_CONFIG"
awk -v id="$deact_id" 'BEGIN{OFS=" "} NR==id{$3="inactive"} {print}' "$ZIVPN_USER_DB" > /tmp/zdb.$$ && mv /tmp/zdb.$$ "$ZIVPN_USER_DB"
systemctl restart zivpn.service
echo -e "\n${GREEN}✓ User '$deact_pass' deactivated (kept in the database, not deleted).${NC}"
pause_return
}
extend_zivpn() {
clear
m_encabezado "${BOLD}RENEW ZIVPN USER${NC}"
if [ ! -s "$ZIVPN_USER_DB" ]; then echo -e "${YELLOW}No users found.${NC}"; pause_return; return; fi
cat -n "$ZIVPN_USER_DB" | awk '{printf "  \033[38;5;240m[\033[38;5;81m%s\033[38;5;240m]\033[0m \033[38;5;245mUser\033[0m \033[38;5;255m%-18s\033[0m \033[38;5;245mExp\033[0m \033[38;5;221m%-12s\033[0m \033[38;5;245mEstado\033[0m \033[38;5;84m%s\033[0m\n", $1, $2, $3, ($4==""?"active":$4)}'
echo ""
echo -e -n " ${WHITE}Enter the user ID to renew:${NC} "; read -r ext_id
if ! [[ "$ext_id" =~ ^[0-9]+$ ]]; then echo -e "${RED}Invalid user ID.${NC}"; pause_return; return; fi
ext_pass=$(sed -n "${ext_id}p" "$ZIVPN_USER_DB" | awk '{print $1}')
current_exp=$(sed -n "${ext_id}p" "$ZIVPN_USER_DB" | awk '{print $2}')
if [ -z "$ext_pass" ]; then echo -e "${RED}ID not found.${NC}"; pause_return; return; fi
echo -e -n " ${WHITE}Validity (days) to add:${NC} "; read -r days
if ! [[ "$days" =~ ^[0-9]+$ ]]; then echo -e "${RED}Invalid number.${NC}"; pause_return; return; fi
new_exp=$(date -d "$current_exp + $days days" +"%Y-%m-%d")
awk -v id="$ext_id" -v ne="$new_exp" 'BEGIN{OFS=" "} NR==id{$2=ne; $3="active"} {print}' "$ZIVPN_USER_DB" > /tmp/zdb.$$ && mv /tmp/zdb.$$ "$ZIVPN_USER_DB"
jq --arg p "$ext_pass" '.auth.config |= ((. + [$p]) | unique)' "$ZIVPN_CONFIG" > /tmp/z.json && mv /tmp/z.json "$ZIVPN_CONFIG"
systemctl restart zivpn.service
echo -e "\n${GREEN}✓ User '$ext_pass' Extended Successfully!${NC}\n New Expiry: ${YELLOW}$new_exp${NC}"
pause_return
}
list_zivpn() {
clear
m_encabezado "${BOLD}ZIVPN USER LIST${NC}"
if [ ! -s "$ZIVPN_USER_DB" ]; then echo -e "\n ${YELLOW}No Users Found En Linea.${NC}\n"
else
printf " %-5s | %-25s | %-15s | %-10s\n" "ID" "PASSWORD" "EXPIRY DATE" "STATUS"
m_div
cat -n "$ZIVPN_USER_DB" | while read -r num user exp status; do
status="${status:-active}"
[ "$status" = "active" ] && st_color="${GREEN}" || st_color="${RED}"
printf " [%-3s] | %-25s | %-15s | ${st_color}%-10s${NC}\n" "$num" "$user" "$exp" "$status"
done
m_div
echo -e " Total Users       : ${YELLOW}$(wc -l < "$ZIVPN_USER_DB")${NC}"
echo -e " Total Active        : ${GREEN}$(awk '{print ($3=="" || $3=="active")}' "$ZIVPN_USER_DB" | grep -c 1)${NC}"
fi
pause_return
}
add_hysteria() {
clear
m_encabezado "${BOLD}CREATE HYSTERIA USER${NC}"
echo -e -n " ${WHITE}Enter password/auth string:${NC} "; read -r new_pass
if grep -qw "^$new_pass" "$HYST_USER_DB" 2>/dev/null || jq -e ".inbounds[0].users[] | select(.auth_str == \"$new_pass\")" "$HYST_CONFIG" >/dev/null; then
echo -e "\n${RED}Error: username/password already exists!${NC}"
pause_return; return
fi
echo -e -n " ${WHITE}Validity (Days):${NC} "; read -r days
echo -e -n " ${WHITE}Quota (GB, 0=unlimited):${NC} "; read -r quota_gb
[[ "$quota_gb" =~ ^[0-9]+$ ]] || quota_gb=0
set_quota "$user" "hysteria2" "$quota_gb"
if ! [[ "$days" =~ ^[0-9]+$ ]]; then echo -e "${RED}Invalid number.${NC}"; pause_return; return; fi
exp_date=$(date -d "+${days} days" +"%Y-%m-%d")
jq ".inbounds[0].users += [{\"auth_str\": \"$new_pass\"}]" "$HYST_CONFIG" > /tmp/h.json && mv /tmp/h.json "$HYST_CONFIG"
echo "$new_pass $exp_date" >> "$HYST_USER_DB"
systemctl restart hysteria-server
OBFS_VAL=$(jq -r '.inbounds[0].obfs' "$HYST_CONFIG" 2>/dev/null || echo "TOM_TUNNEL")
echo -e "\n${GREEN}✓ User created successfully!${NC}"
m_div
echo -e " ${BOLD}IP:${NC}          ${YELLOW}$(server_ip)${NC}"
echo -e " ${BOLD}Domain:${NC}      ${YELLOW}${DOMAIN:-$(server_ip)}${NC}"
echo -e " ${BOLD}Port range:${NC}  ${YELLOW}20000-50000 (-> 36712)${NC}"
echo -e " ${BOLD}User (Password):${NC} ${YELLOW}${new_pass}${NC}"
echo -e " ${BOLD}Obfs:${NC}        ${YELLOW}${OBFS_VAL}${NC}"
echo -e " ${BOLD}Expiration date:${NC} ${YELLOW}${exp_date}${NC}"
m_div
pause_return
}
del_hysteria() {
clear
echo -e "${RED}══════════════════════════════════════════════════════════════${NC}"
echo -e "                 ${BOLD}DELETE USER HYSTERIA${NC}"
echo -e "${RED}══════════════════════════════════════════════════════════════${NC}"
if [ ! -s "$HYST_USER_DB" ]; then echo -e "${YELLOW}No users found.${NC}"; pause_return; return; fi
cat -n "$HYST_USER_DB" | awk '{printf "  \033[38;5;240m[\033[38;5;81m%s\033[38;5;240m]\033[0m \033[38;5;245mUser\033[0m \033[38;5;255m%-18s\033[0m \033[38;5;245mExp\033[0m \033[38;5;221m%s\033[0m\n", $1, $2, $3}'
echo ""
echo -e -n " ${WHITE}Enter the user ID to delete:${NC} "; read -r del_id
if ! [[ "$del_id" =~ ^[0-9]+$ ]]; then echo -e "${RED}Invalid ID.${NC}"; pause_return; return; fi
del_pass=$(sed -n "${del_id}p" "$HYST_USER_DB" | awk '{print $1}')
if [ -z "$del_pass" ]; then echo -e "${RED}ID not found.${NC}"; pause_return; return; fi
jq ".inbounds[0].users |= map(select(.auth_str != \"$del_pass\"))" "$HYST_CONFIG" > /tmp/h.json && mv /tmp/h.json "$HYST_CONFIG"
sed -i "${del_id}d" "$HYST_USER_DB"
systemctl restart hysteria-server
echo -e "\n${GREEN}✓ User '$del_pass' deleted successfully!${NC}"
pause_return
}
extend_hysteria() {
clear
m_encabezado "${BOLD}RENEW HYSTERIA USER${NC}"
if [ ! -s "$HYST_USER_DB" ]; then echo -e "${YELLOW}No users found.${NC}"; pause_return; return; fi
cat -n "$HYST_USER_DB" | awk '{printf "  \033[38;5;240m[\033[38;5;81m%s\033[38;5;240m]\033[0m \033[38;5;245mUser\033[0m \033[38;5;255m%-18s\033[0m \033[38;5;245mExp\033[0m \033[38;5;221m%s\033[0m\n", $1, $2, $3}'
echo ""
echo -e -n " ${WHITE}Enter the user ID to renew:${NC} "; read -r ext_id
if ! [[ "$ext_id" =~ ^[0-9]+$ ]]; then echo -e "${RED}Invalid ID.${NC}"; pause_return; return; fi
ext_pass=$(sed -n "${ext_id}p" "$HYST_USER_DB" | awk '{print $1}')
current_exp=$(sed -n "${ext_id}p" "$HYST_USER_DB" | awk '{print $2}')
if [ -z "$ext_pass" ]; then echo -e "${RED}ID not found.${NC}"; pause_return; return; fi
echo -e -n " ${WHITE}Days to add:${NC} "; read -r days
if ! [[ "$days" =~ ^[0-9]+$ ]]; then echo -e "${RED}Invalid number.${NC}"; pause_return; return; fi
new_exp=$(date -d "$current_exp + $days days" +"%Y-%m-%d")
sed -i "${ext_id}s/.*/$ext_pass $new_exp/" "$HYST_USER_DB"
echo -e "\n${GREEN}✓ User '$ext_pass' renewed successfully!${NC}\n New expiration: ${YELLOW}$new_exp${NC}"
pause_return
}
list_hysteria() {
clear
m_encabezado "${BOLD}HYSTERIA USER LIST${NC}"
if [ ! -s "$HYST_USER_DB" ]; then echo -e "\n ${YELLOW}No active users found.${NC}\n"
else
printf " %-5s | %-25s | %-15s\n" "ID" "PASSWORD (AUTH STRING)" "EXPIRY DATE"
m_div
cat -n "$HYST_USER_DB" | while read -r num user exp; do
printf " [%-3s] | %-25s | %-15s\n" "$num" "$user" "$exp"
done
m_div
echo -e " Total Active Users: ${YELLOW}$(wc -l < "$HYST_USER_DB")${NC}"
fi
pause_return
}
speed_hysteria() {
clear
m_encabezado "${BOLD}EDIT UPLOAD/DOWNLOAD SPEEDS${NC}"
current_up=$(jq -r '.inbounds[0].up_mbps' "$HYST_CONFIG" 2>/dev/null || echo "100")
current_down=$(jq -r '.inbounds[0].down_mbps' "$HYST_CONFIG" 2>/dev/null || echo "100")
echo -e " Current upload speed:    ${YELLOW}${current_up} Mbps${NC}"
echo -e " Current download speed:    ${YELLOW}${current_down} Mbps${NC}\n"
echo -e -n " ${WHITE}Enter new upload speed (Mbps):${NC} "; read -r new_up
echo -e -n " ${WHITE}Enter new download speed (Mbps):${NC} "; read -r new_down
if [[ "$new_up" =~ ^[0-9]+$ ]] && [[ "$new_down" =~ ^[0-9]+$ ]]; then
jq ".inbounds[0].up_mbps = $new_up | .inbounds[0].down_mbps = $new_down" "$HYST_CONFIG" > /tmp/h.json && mv /tmp/h.json "$HYST_CONFIG"
systemctl restart hysteria-server
echo -e "\n${GREEN}✓ Speeds updated successfully!${NC}"
else echo -e "\n${RED}Invalid input. Numbers only.${NC}"; fi
pause_return
}
change_obfs_hysteria() {
clear
m_encabezado "${BOLD}CHANGE HYSTERIA OBFS${NC}"
current_obfs=$(jq -r '.inbounds[0].obfs' "$HYST_CONFIG" 2>/dev/null || echo "TOM_TUNNEL")
echo -e " Current obfuscation: ${YELLOW}${current_obfs}${NC}\n"
echo -e -n " ${WHITE}Enter new obfuscation value:${NC} "; read -r new_obfs
if [ -n "$new_obfs" ]; then
jq ".inbounds[0].obfs = \"$new_obfs\"" "$HYST_CONFIG" > /tmp/h.json && mv /tmp/h.json "$HYST_CONFIG"
systemctl restart hysteria-server
echo -e "\n${GREEN}✓ Obfs updated successfully a: $new_obfs!${NC}"
else echo -e "\n${RED}Action cancelled.${NC}"; fi
pause_return
}
print_hysteria2_link() {
local user="$1" token="$2" encoded_token encoded_obfs insecure
encoded_token=$(jq -nr --arg v "$token" '$v|@uri')
encoded_obfs=$(jq -nr --arg v "$(jq -r '.obfs.salamander.password' "$HYST2_CONFIG")" '$v|@uri')
insecure="1"
echo "hysteria2://${encoded_token}@${DOMAIN}:${HYST2_PORT}?insecure=${insecure}&sni=${DOMAIN}&obfs=salamander&obfs-password=${encoded_obfs}#${user}-HY2"
}
add_hysteria2() {
clear
m_encabezado "${BOLD}CREATE HYSTERIA 2 ACCOUNT${NC}"
echo -e -n " ${WHITE}User:${NC} "; read -r user
[[ "$user" =~ ^[A-Za-z0-9._-]+$ ]] || { echo -e "\n${RED}Invalid user.${NC}"; pause_return; return; }
if awk -v u="$user" '$1 == u {found=1} END {exit !found}' "$HYST2_USER_DB" 2>/dev/null; then
echo -e "\n${RED}User already exists.${NC}"; pause_return; return
fi
echo -e -n " ${WHITE}Validity (Days):${NC} "; read -r days
echo -e -n " ${WHITE}Quota (GB, 0=unlimited):${NC} "; read -r quota_gb
[[ "$quota_gb" =~ ^[0-9]+$ ]] || quota_gb=0
set_quota "$user" "hysteria2" "$quota_gb"
[[ "$days" =~ ^[0-9]+$ ]] && [ "$days" -gt 0 ] || { echo -e "\n${RED}Invalid validity.${NC}"; pause_return; return; }
echo -e -n " ${WHITE}Use a custom token/UUID (e.g. the same one you use in V2Ray)? (y/N):${NC} "; read -r custom_token_prompt
if [[ "$custom_token_prompt" =~ ^[Yy]$ ]]; then
echo -e -n " ${WHITE}Enter custom token/UUID:${NC} "; read -r token
if [[ -z "$token" ]] || [[ "$token" =~ [[:space:]] ]]; then
echo -e "\n${RED}Invalid token: it cannot be empty or contain spaces.${NC}"; pause_return; return
fi
if awk -v t="$token" '$2 == t {found=1} END {exit !found}' "$HYST2_USER_DB" 2>/dev/null; then
echo -e "\n${RED}That token is already in use by another Hysteria 2 user.${NC}"; pause_return; return
fi
else
token=$(cat /proc/sys/kernel/random/uuid)
fi
exp=$(date -d "+${days} days" +%Y-%m-%d)
printf '%s %s %s\n' "$user" "$token" "$exp" >> "$HYST2_USER_DB"
chmod 600 "$HYST2_USER_DB"
echo -e "\n${GREEN}✓ Hysteria 2 account created.${NC}\nUser: $user\nToken: $token\nExpires: $exp\n"
display_quota "$user"
print_hysteria2_link "$user" "$token"
pause_return
}
del_hysteria2() {
clear
m_encabezado "${BOLD}DELETE USER HYSTERIA 2${NC}"
[ -s "$HYST2_USER_DB" ] || { echo -e "${YELLOW}No users found Hysteria 2.${NC}"; pause_return; return; }
nl -w2 -s'. ' "$HYST2_USER_DB"
echo -e -n " ${WHITE}User ID to delete:${NC} "; read -r id
[[ "$id" =~ ^[0-9]+$ ]] || { echo -e "\n${RED}Invalid ID.${NC}"; pause_return; return; }
user=$(sed -n "${id}p" "$HYST2_USER_DB" | awk '{print $1}')
[ -n "$user" ] || { echo -e "\n${RED}ID not found.${NC}"; pause_return; return; }
sed -i "${id}d" "$HYST2_USER_DB"
echo -e "\n${GREEN}✓ Hysteria 2 user '$user' deleted.${NC}"
pause_return
}
extend_hysteria2() {
clear
m_encabezado "${BOLD}RENEW HYSTERIA 2 USER${NC}"
[ -s "$HYST2_USER_DB" ] || { echo -e "${YELLOW}No users found Hysteria 2.${NC}"; pause_return; return; }
nl -w2 -s'. ' "$HYST2_USER_DB"
echo -e -n " ${WHITE}User ID to renew:${NC} "; read -r id
[[ "$id" =~ ^[0-9]+$ ]] || { echo -e "\n${RED}Invalid ID.${NC}"; pause_return; return; }
line=$(sed -n "${id}p" "$HYST2_USER_DB")
user=$(awk '{print $1}' <<< "$line"); token=$(awk '{print $2}' <<< "$line"); old_exp=$(awk '{print $3}' <<< "$line")
[ -n "$user" ] || { echo -e "\n${RED}ID not found.${NC}"; pause_return; return; }
echo -e -n " ${WHITE}Days to add:${NC} "; read -r days
[[ "$days" =~ ^[0-9]+$ ]] && [ "$days" -gt 0 ] || { echo -e "\n${RED}Invalid validity.${NC}"; pause_return; return; }
base="$old_exp"; [ "$old_exp" \< "$(date +%Y-%m-%d)" ] && base="$(date +%Y-%m-%d)"
new_exp=$(date -d "$base +${days} days" +%Y-%m-%d)
sed -i "${id}s/.*/$user $token $new_exp/" "$HYST2_USER_DB"
echo -e "\n${GREEN}✓ Hysteria 2 User renewed until $new_exp.${NC}"
pause_return
}
list_hysteria2() {
clear
m_encabezado "${BOLD}HYSTERIA 2 USER LIST${NC}"
if [ -s "$HYST2_USER_DB" ]; then nl -w2 -s'. ' "$HYST2_USER_DB"; else echo -e "${YELLOW}No users found.${NC}"; fi
pause_return
}
show_hysteria2() {
clear
m_encabezado "${BOLD}ENLACE HYSTERIA 2${NC}"
[ -s "$HYST2_USER_DB" ] || { echo -e "${YELLOW}No users found Hysteria 2.${NC}"; pause_return; return; }
nl -w2 -s'. ' "$HYST2_USER_DB"
echo -e -n " ${WHITE}User ID:${NC} "; read -r id
line=$(sed -n "${id}p" "$HYST2_USER_DB")
user=$(awk '{print $1}' <<< "$line"); token=$(awk '{print $2}' <<< "$line")
[ -n "$user" ] || { echo -e "\n${RED}ID not found.${NC}"; pause_return; return; }
echo
print_hysteria2_link "$user" "$token"
pause_return
}
add_xray() {
clear
m_encabezado "${BOLD}CREATE XRAY ACCOUNT${NC}"
echo -e " [${YELLOW}1${NC}] VLESS (TCP, WS, XHTTP, HTTPUpgrade Y gRPC)"
echo -e " [${YELLOW}2${NC}] VMESS (TCP, WS, XHTTP, HTTPUpgrade Y gRPC)"
echo -e " [${YELLOW}3${NC}] TROJAN (TLS)"
echo -e " [${YELLOW}4${NC}] ALL-IN-ONE (VLESS + VMESS + TROJAN)"
echo -e -n " ${WHITE}Select Protocol:${NC} "; read -r prot
echo -e -n " ${WHITE}Username:${NC} "; read -r user
if grep -qw "^$user" /etc/xray/vless.txt /etc/xray/vmess.txt /etc/xray/trojan.txt 2>/dev/null; then
echo -e "${RED}Username already exists!${NC}"; pause_return; return
fi
echo -e -n " ${WHITE}Validity (Days):${NC} "; read -r masa
echo -e -n " ${WHITE}Quota (GB, 0=unlimited):${NC} "; read -r quota_gb
[[ "$quota_gb" =~ ^[0-9]+$ ]] || quota_gb=0
set_quota "$user" "xray" "$quota_gb"
exp=$(date -d "+${masa} days" +"%Y-%m-%d")
echo -e -n " ${WHITE}Do you want to use a custom UUID? (y/N):${NC} "; read -r custom_uuid_prompt
if [[ "$custom_uuid_prompt" =~ ^[Yy]$ ]]; then
echo -e -n " ${WHITE}Enter custom UUID:${NC} "; read -r uuid
else
uuid=$(cat /proc/sys/kernel/random/uuid)
fi
pass="TOM_TUNNEL${uuid:0:6}"
VLESS_TAGS='["vless-tls-dispatcher","vless-tcp-http","vless-plain-public","vless-ws","vless-xhttp","vless-xhttp-80","vless-httpupgrade","vless-grpc","vless-grpc-ntls","vless-kcp-ntls"]'
VMESS_TAGS='["vmess-tcp-http","vmess-ws","vmess-xhttp","vmess-httpupgrade","vmess-grpc","vmess-grpc-ntls","vmess-kcp-ntls"]'
TROJAN_TAGS='["trojan-ws"]'
if [ "$prot" == "1" ]; then
jq --arg uuid "$uuid" --arg user "$user" --argjson tags "$VLESS_TAGS" \
'(.inbounds[] | select(.tag as $t | $tags | index($t)) | .settings.clients) += [{"id": $uuid, "email": $user}]' \
/etc/xray/config.json > /tmp/x.json && mv /tmp/x.json /etc/xray/config.json
echo "$user $uuid $exp" >> /etc/xray/vless.txt
clear
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
echo -e "                   ${BOLD}VLESS ACCOUNT CREATED${NC}"
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
echo -e "User  : $user\nExpires   : $exp"
echo -e "\n${YELLOW}[ VLESS TLS / SHARED PORT 443 ]${NC}\n"
echo -e "TCP HTTP: vless://${uuid}@${DOMAIN}:443?type=tcp&headerType=http&security=tls&encryption=none&host=${DOMAIN}&path=%2Fvless-tcp&sni=${DOMAIN}${INSECURE_PARAM}#${user}-VLESS-TCP"
echo -e "WS: vless://${uuid}@${DOMAIN}:443?type=ws&security=tls&encryption=none&path=%2Fvless&host=${DOMAIN}&sni=${DOMAIN}${INSECURE_PARAM}#${user}-VLESS-WS"
echo -e "XHTTP: vless://${uuid}@${DOMAIN}:443?type=xhttp&security=tls&encryption=none&path=%2Fxhttp&host=${DOMAIN}&sni=${DOMAIN}${INSECURE_PARAM}&mode=auto&alpn=h2%2Chttp%2F1.1#${user}-VLESS-XHTTP"
echo -e "HTTPUp: vless://${uuid}@${DOMAIN}:443?type=httpupgrade&security=tls&encryption=none&path=%2Fhttpupgrade&host=${DOMAIN}&sni=${DOMAIN}${INSECURE_PARAM}#${user}-VLESS-HTTPUp"
echo -e "gRPC: vless://${uuid}@${DOMAIN}:443?type=grpc&security=tls&encryption=none&serviceName=grpc-svc&sni=${DOMAIN}${INSECURE_PARAM}&alpn=h2#${user}-VLESS-gRPC"
echo -e "${YELLOW}[ VLESS NTLS (80/8080/8880/8081) ]${NC}"
echo -e "TCP: vless://${uuid}@${DOMAIN}:80?type=tcp&headerType=http&security=none&encryption=none&path=%2Fvless-tcp&host=${DOMAIN}#${user}-VLESS-NTLS-TCP"
echo -e "WS: vless://${uuid}@${DOMAIN}:80?type=ws&security=none&encryption=none&path=%2Fvless&host=${DOMAIN}#${user}-VLESS-NTLS-WS"
echo -e "XHTTP: vless://${uuid}@${DOMAIN}:80?type=xhttp&security=none&encryption=none&path=%2Fxhttp&host=${DOMAIN}&mode=auto#${user}-VLESS-NTLS-XHTTP"
echo -e "HUP: vless://${uuid}@${DOMAIN}:80?type=httpupgrade&security=none&encryption=none&path=%2Fhttpupgrade&host=${DOMAIN}#${user}-VLESS-NTLS-HTTPUp"
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
elif [ "$prot" == "2" ]; then
jq --arg uuid "$uuid" --arg user "$user" --argjson tags "$VMESS_TAGS" \
'(.inbounds[] | select(.tag as $t | $tags | index($t)) | .settings.clients) += [{"id": $uuid, "alterId": 0, "email": $user}]' \
/etc/xray/config.json > /tmp/x.json && mv /tmp/x.json /etc/xray/config.json
echo "$user $uuid $exp" >> /etc/xray/vmess.txt
clear
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
echo -e "                   ${BOLD}VMESS ACCOUNT CREATED${NC}"
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
echo -e "User: $user\nExpires: $exp"
display_quota "$user"
echo -e "\n${YELLOW}[ VMESS TLS / PORT 443 ]${NC}"
VMESS_TCP_JSON="{\"v\":\"2\",\"ps\":\"${user}-TLS-TCP\",\"add\":\"${DOMAIN}\",\"port\":\"443\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"tcp\",\"type\":\"http\",\"host\":\"${DOMAIN}\",\"path\":\"/vmess-tcp\",\"tls\":\"tls\",\"sni\":\"${DOMAIN}\"}"
echo -e "TCP: vmess://$(echo -n "$VMESS_TCP_JSON" | base64 -w 0)"
VMESS_WS_JSON="{\"v\":\"2\",\"ps\":\"${user}-TLS-WS\",\"add\":\"${DOMAIN}\",\"port\":\"443\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"ws\",\"type\":\"none\",\"host\":\"${DOMAIN}\",\"path\":\"/vmess\",\"tls\":\"tls\",\"sni\":\"${DOMAIN}\"}"
echo -e "WS: vmess://$(echo -n "$VMESS_WS_JSON" | base64 -w 0)"
VMESS_XHTTP_JSON="{\"v\":\"2\",\"ps\":\"${user}-TLS-XHTTP\",\"add\":\"${DOMAIN}\",\"port\":\"443\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"xhttp\",\"type\":\"none\",\"host\":\"${DOMAIN}\",\"path\":\"/vmess-xhttp\",\"tls\":\"tls\",\"sni\":\"${DOMAIN}\"}"
echo -e "XHTTP: vmess://$(echo -n "$VMESS_XHTTP_JSON" | base64 -w 0)"
VMESS_HUP_JSON="{\"v\":\"2\",\"ps\":\"${user}-TLS-HUP\",\"add\":\"${DOMAIN}\",\"port\":\"443\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"httpupgrade\",\"type\":\"none\",\"host\":\"${DOMAIN}\",\"path\":\"/vmess-hup\",\"tls\":\"tls\",\"sni\":\"${DOMAIN}\"}"
echo -e "HTTPUp: vmess://$(echo -n "$VMESS_HUP_JSON" | base64 -w 0)"
VMESS_GRPC_JSON="{\"v\":\"2\",\"ps\":\"${user}-TLS-gRPC\",\"add\":\"${DOMAIN}\",\"port\":\"443\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"grpc\",\"type\":\"none\",\"host\":\"\",\"path\":\"\",\"serviceName\":\"vmess-grpc-svc\",\"tls\":\"tls\",\"sni\":\"${DOMAIN}\"}"
echo -e "gRPC: vmess://$(echo -n "$VMESS_GRPC_JSON" | base64 -w 0)"
echo -e "\n${YELLOW}[ VMESS NTLS / PORT 80/8080/8880/8081 ]${NC}"
VMESS_NTCP_JSON="{\"v\":\"2\",\"ps\":\"${user}-NTLS-TCP\",\"add\":\"${DOMAIN}\",\"port\":\"80\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"tcp\",\"type\":\"http\",\"host\":\"${DOMAIN}\",\"path\":\"/vmess-tcp\",\"tls\":\"\"}"
echo -e "TCP: vmess://$(echo -n "$VMESS_NTCP_JSON" | base64 -w 0)"
VMESS_NWS_JSON="{\"v\":\"2\",\"ps\":\"${user}-NTLS-WS\",\"add\":\"${DOMAIN}\",\"port\":\"80\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"ws\",\"type\":\"none\",\"host\":\"${DOMAIN}\",\"path\":\"/vmess\",\"tls\":\"\"}"
echo -e "WS: vmess://$(echo -n "$VMESS_NWS_JSON" | base64 -w 0)"
VMESS_NXHTTP_JSON="{\"v\":\"2\",\"ps\":\"${user}-NTLS-XHTTP\",\"add\":\"${DOMAIN}\",\"port\":\"80\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"xhttp\",\"type\":\"none\",\"host\":\"${DOMAIN}\",\"path\":\"/vmess-xhttp\",\"tls\":\"\"}"
echo -e "XHTTP: vmess://$(echo -n "$VMESS_NXHTTP_JSON" | base64 -w 0)"
VMESS_NHUP_JSON="{\"v\":\"2\",\"ps\":\"${user}-NTLS-HUP\",\"add\":\"${DOMAIN}\",\"port\":\"80\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"httpupgrade\",\"type\":\"none\",\"host\":\"${DOMAIN}\",\"path\":\"/vmess-hup\",\"tls\":\"\"}"
echo -e "HTTPUp: vmess://$(echo -n "$VMESS_NHUP_JSON" | base64 -w 0)"
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
elif [ "$prot" == "3" ]; then
jq --arg pass "$pass" --arg user "$user" --argjson tags "$TROJAN_TAGS" \
'(.inbounds[] | select(.tag as $t | $tags | index($t)) | .settings.clients) += [{"password": $pass, "email": $user}]' \
/etc/xray/config.json > /tmp/x.json && mv /tmp/x.json /etc/xray/config.json
echo "$user $pass $exp" >> /etc/xray/trojan.txt
clear
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
echo -e "                   ${BOLD}TROJAN ACCOUNT CREATED${NC}"
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
echo -e "User: $user\nPassword: $pass\nExpires: $exp"
display_quota "$user"
echo -e "\n${YELLOW}TLS (443):${NC}\ntrojan://${pass}@${DOMAIN}:443?type=ws&security=tls&path=%2Ftrojan&host=${DOMAIN}&sni=${DOMAIN}${INSECURE_PARAM}#${user}"
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
elif [ "$prot" == "4" ]; then
jq --arg uuid "$uuid" --arg pass "$pass" --arg user "$user" \
--argjson vtags "$VLESS_TAGS" --argjson mtags "$VMESS_TAGS" --argjson ttags "$TROJAN_TAGS" \
'(.inbounds[] | select(.tag as $t | $vtags | index($t)) | .settings.clients) += [{"id": $uuid, "email": $user}]
| (.inbounds[] | select(.tag as $t | $mtags | index($t)) | .settings.clients) += [{"id": $uuid, "alterId": 0, "email": $user}]
| (.inbounds[] | select(.tag as $t | $ttags | index($t)) | .settings.clients) += [{"password": $pass, "email": $user}]' \
/etc/xray/config.json > /tmp/x.json && mv /tmp/x.json /etc/xray/config.json
echo "$user $uuid $exp" >> /etc/xray/vless.txt
echo "$user $uuid $exp" >> /etc/xray/vmess.txt
echo "$user $pass $exp" >> /etc/xray/trojan.txt
clear
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
echo -e "               ${BOLD}ALL-IN-ONE ACCOUNT CREATED${NC}"
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
echo -e "User: $user\nExpires:   $exp"
m_div
echo -e "\n${YELLOW}[ VLESS TLS / SHARED PORT 443 ]${NC}"
echo -e "TCP HTTP: vless://${uuid}@${DOMAIN}:443?type=tcp&headerType=http&security=tls&encryption=none&host=${DOMAIN}&path=%2Fvless-tcp&sni=${DOMAIN}${INSECURE_PARAM}#${user}-VLESS-TCP"
echo -e "WS: vless://${uuid}@${DOMAIN}:443?type=ws&security=tls&encryption=none&path=%2Fvless&host=${DOMAIN}&sni=${DOMAIN}${INSECURE_PARAM}#${user}-VLESS-WS"
echo -e "XHTTP: vless://${uuid}@${DOMAIN}:443?type=xhttp&security=tls&encryption=none&path=%2Fxhttp&host=${DOMAIN}&sni=${DOMAIN}${INSECURE_PARAM}&mode=auto&alpn=h2%2Chttp%2F1.1#${user}-VLESS-XHTTP"
echo -e "HTTPUp: vless://${uuid}@${DOMAIN}:443?type=httpupgrade&security=tls&encryption=none&path=%2Fhttpupgrade&host=${DOMAIN}&sni=${DOMAIN}${INSECURE_PARAM}#${user}-VLESS-HTTPUp"
echo -e "gRPC: vless://${uuid}@${DOMAIN}:443?type=grpc&security=tls&encryption=none&serviceName=grpc-svc&sni=${DOMAIN}${INSECURE_PARAM}&alpn=h2#${user}-VLESS-gRPC"
echo -e "${YELLOW}[ VLESS NTLS (80/8080/8880/8081) ]${NC}"
echo -e "TCP: vless://${uuid}@${DOMAIN}:80?type=tcp&headerType=http&security=none&encryption=none&path=%2Fvless-tcp&host=${DOMAIN}#${user}-VLESS-NTLS-TCP"
echo -e "WS: vless://${uuid}@${DOMAIN}:80?type=ws&security=none&encryption=none&path=%2Fvless&host=${DOMAIN}#${user}-VLESS-NTLS-WS"
echo -e "XHTTP: vless://${uuid}@${DOMAIN}:80?type=xhttp&security=none&encryption=none&path=%2Fxhttp&host=${DOMAIN}&mode=auto#${user}-VLESS-NTLS-XHTTP"
echo -e "HUP: vless://${uuid}@${DOMAIN}:80?type=httpupgrade&security=none&encryption=none&path=%2Fhttpupgrade&host=${DOMAIN}#${user}-VLESS-NTLS-HTTPUp"
echo -e "\n${YELLOW}[ VMESS TLS / PORT 443 ]${NC}"
VMESS_TCP_JSON="{\"v\":\"2\",\"ps\":\"${user}-TLS-TCP\",\"add\":\"${DOMAIN}\",\"port\":\"443\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"tcp\",\"type\":\"http\",\"host\":\"${DOMAIN}\",\"path\":\"/vmess-tcp\",\"tls\":\"tls\",\"sni\":\"${DOMAIN}\"}"
echo -e "TCP: vmess://$(echo -n "$VMESS_TCP_JSON" | base64 -w 0)"
VMESS_WS_JSON="{\"v\":\"2\",\"ps\":\"${user}-TLS-WS\",\"add\":\"${DOMAIN}\",\"port\":\"443\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"ws\",\"type\":\"none\",\"host\":\"${DOMAIN}\",\"path\":\"/vmess\",\"tls\":\"tls\",\"sni\":\"${DOMAIN}\"}"
echo -e "WS: vmess://$(echo -n "$VMESS_WS_JSON" | base64 -w 0)"
VMESS_XHTTP_JSON="{\"v\":\"2\",\"ps\":\"${user}-TLS-XHTTP\",\"add\":\"${DOMAIN}\",\"port\":\"443\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"xhttp\",\"type\":\"none\",\"host\":\"${DOMAIN}\",\"path\":\"/vmess-xhttp\",\"tls\":\"tls\",\"sni\":\"${DOMAIN}\"}"
echo -e "XHTTP: vmess://$(echo -n "$VMESS_XHTTP_JSON" | base64 -w 0)"
VMESS_HUP_JSON="{\"v\":\"2\",\"ps\":\"${user}-TLS-HUP\",\"add\":\"${DOMAIN}\",\"port\":\"443\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"httpupgrade\",\"type\":\"none\",\"host\":\"${DOMAIN}\",\"path\":\"/vmess-hup\",\"tls\":\"tls\",\"sni\":\"${DOMAIN}\"}"
echo -e "HTTPUp: vmess://$(echo -n "$VMESS_HUP_JSON" | base64 -w 0)"
VMESS_GRPC_JSON="{\"v\":\"2\",\"ps\":\"${user}-TLS-gRPC\",\"add\":\"${DOMAIN}\",\"port\":\"443\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"grpc\",\"type\":\"none\",\"host\":\"\",\"path\":\"\",\"serviceName\":\"vmess-grpc-svc\",\"tls\":\"tls\",\"sni\":\"${DOMAIN}\"}"
echo -e "gRPC: vmess://$(echo -n "$VMESS_GRPC_JSON" | base64 -w 0)"
echo -e "\n${YELLOW}[ VMESS NTLS / PORT 80/8080/8880/8081 ]${NC}"
VMESS_NTCP_JSON="{\"v\":\"2\",\"ps\":\"${user}-NTLS-TCP\",\"add\":\"${DOMAIN}\",\"port\":\"80\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"tcp\",\"type\":\"http\",\"host\":\"${DOMAIN}\",\"path\":\"/vmess-tcp\",\"tls\":\"\"}"
echo -e "TCP: vmess://$(echo -n "$VMESS_NTCP_JSON" | base64 -w 0)"
VMESS_NWS_JSON="{\"v\":\"2\",\"ps\":\"${user}-NTLS-WS\",\"add\":\"${DOMAIN}\",\"port\":\"80\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"ws\",\"type\":\"none\",\"host\":\"${DOMAIN}\",\"path\":\"/vmess\",\"tls\":\"\"}"
echo -e "WS: vmess://$(echo -n "$VMESS_NWS_JSON" | base64 -w 0)"
VMESS_NXHTTP_JSON="{\"v\":\"2\",\"ps\":\"${user}-NTLS-XHTTP\",\"add\":\"${DOMAIN}\",\"port\":\"80\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"xhttp\",\"type\":\"none\",\"host\":\"${DOMAIN}\",\"path\":\"/vmess-xhttp\",\"tls\":\"\"}"
echo -e "XHTTP: vmess://$(echo -n "$VMESS_NXHTTP_JSON" | base64 -w 0)"
VMESS_NHUP_JSON="{\"v\":\"2\",\"ps\":\"${user}-NTLS-HUP\",\"add\":\"${DOMAIN}\",\"port\":\"80\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"httpupgrade\",\"type\":\"none\",\"host\":\"${DOMAIN}\",\"path\":\"/vmess-hup\",\"tls\":\"\"}"
echo -e "HTTPUp: vmess://$(echo -n "$VMESS_NHUP_JSON" | base64 -w 0)"
echo -e "\n${YELLOW}[ TROJAN TLS (443) ]${NC}\ntrojan://${pass}@${DOMAIN}:443?type=ws&security=tls&path=%2Ftrojan&host=${DOMAIN}&sni=${DOMAIN}${INSECURE_PARAM}#${user}"
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
fi
systemctl restart xray
pause_return
}
del_xray() {
clear
echo -e "${RED}══════════════════════════════════════════════════════════════${NC}"
echo -e "                   ${BOLD}DELETE XRAY ACCOUNT${NC}"
echo -e "${RED}══════════════════════════════════════════════════════════════${NC}"
mapfile -t users < <(cat /etc/xray/*.txt 2>/dev/null | awk '{print $1}' | sort -u)
if [ ${#users[@]} -eq 0 ]; then
echo -e "${YELLOW}No Xray users found.${NC}"; pause_return; return
fi
for i in "${!users[@]}"; do printf "  [${YELLOW}%02d${NC}] %s\n" $((i+1)) "${users[$i]}"; done
echo -e "\n  [${YELLOW}00${NC}] Cancel\n"
echo -e -n "  ${WHITE}Select a user to delete:${NC} "; read -r idx
if [[ "$idx" == "00" || "$idx" == "0" ]]; then return; fi
if ! [[ "$idx" =~ ^[0-9]+$ ]] || [ "$idx" -le 0 ] || [ "$idx" -gt "${#users[@]}" ]; then
echo -e "${RED}Invalid selection.${NC}"; pause_return; return
fi
user="${users[$((idx-1))]}"
jq "(.inbounds[].settings.clients) |= map(select(.email != \"$user\"))" /etc/xray/config.json > /tmp/x.json && mv /tmp/x.json /etc/xray/config.json
sed -i "/^$user /d" /etc/xray/vless.txt /etc/xray/vmess.txt /etc/xray/trojan.txt 2>/dev/null
systemctl restart xray
echo -e "\n${GREEN}✓ User $user deleted successfully.${NC}"
pause_return
}
renew_xray() {
clear
m_encabezado "${BOLD}RENEW XRAY ACCOUNT${NC}"
echo -e -n " ${WHITE}User to renew:${NC} "; read -r user
if ! grep -qw "^$user" /etc/xray/vless.txt /etc/xray/vmess.txt /etc/xray/trojan.txt 2>/dev/null; then
echo -e "${RED}User not found.${NC}"; pause_return; return
fi
echo -e -n " ${WHITE}Days to add:${NC} "; read -r days
for proto in vless vmess trojan; do
if grep -qw "^$user" "/etc/xray/${proto}.txt"; then
current_exp=$(grep -w "^$user" "/etc/xray/${proto}.txt" | awk '{print $3}')
new_exp=$(date -d "$current_exp + $days days" +"%Y-%m-%d")
sed -i "s/^$user .* $current_exp/$(grep -w "^$user" "/etc/xray/${proto}.txt" | awk '{print $1 " " $2}') $new_exp/" "/etc/xray/${proto}.txt"
fi
done
echo -e "\n${GREEN}✓ User '$user' renewed successfully.${NC}\nNew expiration: $new_exp"
pause_return
}
show_xray() {
clear
m_encabezado "${BOLD}SHOW XRAY CONFIGURATION LINKS${NC}"
echo -e -n " ${WHITE}User a ver:${NC} "; read -r user
local found=0
if grep -qw "^$user" /etc/xray/vless.txt; then
uuid=$(grep -w "^$user" /etc/xray/vless.txt | awk '{print $2}')
echo -e "${YELLOW}VLESS TLS (443):${NC}\nvless://${uuid}@${DOMAIN}:443?type=ws&security=tls&encryption=none&path=%2Fvless&host=${DOMAIN}&sni=${DOMAIN}${INSECURE_PARAM}#${user}"
echo -e "\n${YELLOW}VLESS NTLS (80):${NC}\nvless://${uuid}@${DOMAIN}:80?type=ws&security=none&encryption=none&path=%2Fvless&host=${DOMAIN}#${user}\n"
echo -e "${YELLOW}VLESS NTLS XHTTP (80/8080/8880/8081):${NC}\nvless://${uuid}@${DOMAIN}:8081?type=xhttp&security=none&encryption=none&path=%2Fxhttp&host=${DOMAIN}&mode=auto#${user}-XHTTP\n"
found=1
fi
if grep -qw "^$user" /etc/xray/vmess.txt; then
uuid=$(grep -w "^$user" /etc/xray/vmess.txt | awk '{print $2}')
VMESS_TLS_JSON="{\"v\":\"2\",\"ps\":\"${user}-TLS\",\"add\":\"${DOMAIN}\",\"port\":\"443\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"ws\",\"type\":\"none\",\"host\":\"${DOMAIN}\",\"path\":\"/vmess\",\"tls\":\"tls\",\"sni\":\"${DOMAIN}\"}"
echo -e "${YELLOW}VMESS TLS (443):${NC}\nvmess://$(echo -n "$VMESS_TLS_JSON" | base64 -w 0)"
VMESS_NTLS_JSON="{\"v\":\"2\",\"ps\":\"${user}-NTLS\",\"add\":\"${DOMAIN}\",\"port\":\"80\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"ws\",\"type\":\"none\",\"host\":\"${DOMAIN}\",\"path\":\"/vmess\",\"tls\":\"\"}"
echo -e "\n${YELLOW}VMESS NTLS (80):${NC}\nvmess://$(echo -n "$VMESS_NTLS_JSON" | base64 -w 0)\n"
VMESS_NTLS_XHTTP_JSON="{\"v\":\"2\",\"ps\":\"${user}-NTLS-XHTTP\",\"add\":\"${DOMAIN}\",\"port\":\"8081\",\"id\":\"${uuid}\",\"aid\":\"0\",\"net\":\"xhttp\",\"type\":\"none\",\"host\":\"${DOMAIN}\",\"path\":\"/vmess-xhttp\",\"tls\":\"\"}"
echo -e "\n${YELLOW}VMESS NTLS XHTTP (80/8080/8880/8081):${NC}\nvmess://$(echo -n "$VMESS_NTLS_XHTTP_JSON" | base64 -w 0)\n"
found=1
fi
if grep -qw "^$user" /etc/xray/trojan.txt; then
pass=$(grep -w "^$user" /etc/xray/trojan.txt | awk '{print $2}')
echo -e "${YELLOW}TROJAN TLS (443):${NC}\ntrojan://${pass}@${DOMAIN}:443?type=ws&security=tls&path=%2Ftrojan&host=${DOMAIN}&sni=${DOMAIN}${INSECURE_PARAM}#${user}\n"
found=1
fi
if [ "$found" -eq 0 ]; then echo -e "${RED}User not found in any protocol.${NC}"; fi
pause_return
}
list_real_users() { awk -F: '$3 >= 1000 && $1 != "nobody" && $1 != "systemd-network" && $1 != "messagebus" {print $1}' /etc/passwd 2>/dev/null; }
display_name_for_user() {
local u="$1"
if grep -qx "$u" "$TOKEN_USERS_DB" 2>/dev/null; then
local nombre
nombre="$(getent passwd "$u" | cut -d: -f5)"
[ -n "$nombre" ] && { echo "$nombre"; return; }
fi
echo "$u"
}
select_user() {
local purpose="$1"
mapfile -t USERS < <(list_real_users)
if [ "${#USERS[@]}" -eq 0 ]; then echo -e "${RED}No active user accounts found.${NC}"; return 1; fi
clear
m_encabezado "${WHITE}${BOLD}$purpose${NC}"
for i in "${!USERS[@]}"; do printf "  [${YELLOW}%02d${NC}] %s\n" $((i+1)) "$(display_name_for_user "${USERS[$i]}")"; done
echo -e "\n  [${YELLOW}00${NC}] Back\n"
echo -e -n "  ${WHITE}Select an account number:${NC} "; read -r idx
[[ "$idx" == "00" || "$idx" == "0" ]] && return 1
if ! [[ "$idx" =~ ^[0-9]+$ ]] || [ "$idx" -lt 1 ] || [ "$idx" -gt "${#USERS[@]}" ]; then echo -e "${RED}  Invalid selection.${NC}"; return 1; fi
SELECTED_USER="${USERS[$((idx-1))]}"
return 0
}
create_user() {
clear
m_encabezado "${BOLD}CREATE NEW SSH USER${NC}"
echo -e "  ${YELLOW}(Enter 00 in any field to cancel and go back)${NC}\n"
while true; do
echo -e -n "  ${WHITE}Username:${NC} "; read -r user
user="$(echo -n "$user" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
[ "$user" = "00" ] && return
if [ -z "$user" ]; then echo -e "${RED}  Error: username cannot be empty.${NC}\n"; continue; fi
if ! [[ "$user" =~ ^[^[:space:]]{1,32}$ ]]; then echo -e "${RED}  Error: username cannot contain spaces (max. 32 characters).${NC}\n"; continue; fi
if id "$user" >/dev/null 2>&1; then echo -e "${RED}  Error: username '$user' already exists.${NC}\n"; continue; fi
break
done
while true; do
echo -e -n "  ${WHITE}Password:${NC} "; read -r pass
pass="$(echo -n "$pass" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
[ "$pass" = "00" ] && return
if [ -z "$pass" ]; then echo -e "${RED}  Error: password cannot be empty.${NC}\n"; continue; fi
if [[ "$pass" =~ [[:space:]] ]]; then echo -e "${RED}  Error: password cannot contain spaces.${NC}\n"; continue; fi
break
done
while true; do
echo -e -n "  ${WHITE}Valid for (days):${NC} "; read -r days
days="$(echo -n "$days" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
[ "$days" = "00" ] && return
if ! [[ "$days" =~ ^[0-9]+$ ]] || [ "$days" -eq 0 ]; then echo -e "${RED}  Error: enter a number of days greater than 0.${NC}\n"; continue; fi
break
done
while true; do
echo -e -n "  ${WHITE}Simultaneous connection limit (0 = unlimited):${NC} "; read -r conn_limit
conn_limit="$(echo -n "$conn_limit" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
[ "$conn_limit" = "00" ] && return
[ -z "$conn_limit" ] && conn_limit=0
if ! [[ "$conn_limit" =~ ^[0-9]+$ ]]; then echo -e "${RED}  Error: enter a number.${NC}\n"; continue; fi
break
done
ua_err=$(useradd --badname -e "$(date -d "+$days days" +%Y-%m-%d)" -s /bin/false -M "$user" 2>&1 1>/dev/null)
if [ $? -ne 0 ]; then
echo -e "\n${RED}  Error: could not create user '$user'.${NC}"
echo -e "  ${YELLOW}Detalle:${NC} ${ua_err:-unknown}"
echo "$(date '+%F %T') create_user FAILED useradd user=$user :: ${ua_err:-unknown}" >> /var/log/tomtunnel-menu-errors.log
pause_return; return
fi
cp_err=$(echo "$user:$pass" | chpasswd 2>&1 1>/dev/null)
if [ $? -ne 0 ]; then
echo -e "\n${RED}  Error: Could not set the password. Removing incomplete account...${NC}"
echo -e "  ${YELLOW}Detalle:${NC} ${cp_err:-unknown}"
echo "$(date '+%F %T') create_user FAILED chpasswd user=$user :: ${cp_err:-unknown}" >> /var/log/tomtunnel-menu-errors.log
userdel -f "$user" 2>/dev/null
pause_return; return
fi
sed -i "/^$user /d" "$SSH_LIMIT_DB" 2>/dev/null
if [ "$conn_limit" -gt 0 ]; then echo "$user $conn_limit" >> "$SSH_LIMIT_DB"; fi
IP=$(curl -s ipv4.icanhazip.com)
CURRENT_NS=$(grep 'ExecStart=' /etc/systemd/system/server-sldns.service 2>/dev/null | sed 's/.*server\.key \([^ ]*\) .*/\1/')
clear
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
echo -e "                   ${BOLD}ACCOUNT CREATED SUCCESSFULLY${NC}"
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
echo -e "  ${BOLD}Domain/Host${NC}: ${YELLOW}$DOMAIN${NC}"
echo -e "  ${BOLD}IP address${NC} : ${YELLOW}$IP${NC}"
echo -e "  ${BOLD}Username${NC}   : ${YELLOW}$user${NC}"
echo -e "  ${BOLD}Password${NC}   : ${YELLOW}$pass${NC}"
echo -e "  ${BOLD}Expiration${NC}     : ${YELLOW}$(date -d "+$days days" +%Y-%m-%d)${NC}"
echo -e "  ${BOLD}Connection limit${NC}: ${YELLOW}$([ "$conn_limit" -gt 0 ] && echo "$conn_limit" || echo "Unlimited")${NC}"
m_div
echo -e "  SSH Port   : 22, 299"
echo -e "  SSL/TLS    : 443"
echo -e "  SSL/WS     : 443"
echo -e "  WebSocket  : 80, 8080, 8880, 2082, 2086, 25"
echo -e "  BHTTP      : 8180, 8280"
echo -e "  HCR        : 8780"
echo -e "  SlowDNS    : 53"
echo -e "  BadVPN     : 7300"
echo -e "  UDP Custom : 1-65535"
m_div
echo -e "  ${BOLD}Payload HTTP     :${NC}"
echo -e "  ${YELLOW}GET / HTTP/1.1[crlf]Host: ${DOMAIN}[crlf]Connection: upgrade[crlf]Upgrade: websocket[crlf][crlf]${NC}"
echo -e ""
echo -e "  ${BOLD}Payload Mejorado :${NC}"
echo -e "  ${YELLOW}GET / HTTP/1.1[crlf]Host: bug.com[crlf][crlf]PATCH / HTTP/1.1[crlf]Host: ${DOMAIN}[crlf]Connection: upgrade[crlf]Upgrade: websocket[crlf][crlf]${NC}"
m_div
echo -e "  ${BOLD}SlowDNS NS ${NC}: ${YELLOW}${CURRENT_NS:-No configurado}${NC}"
echo -e "  ${BOLD}DNS PUB KEY${NC}: 7fbd1f8aa0abfe15a7903e837f78aba39cf61d36f183bd604daa2fe4ef3b7b59"
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
pause_return
}
set_token_password() {
clear
m_encabezado "${BOLD}GLOBAL TOKEN PASSWORD${NC}"
echo -e "  ${YELLOW}(Enter 00 to cancel and go back)${NC}\n"
if [ -s "$TOKEN_PASS_DB" ]; then
echo -e "  ${WHITE}Current password:${NC} ${YELLOW}$(cat "$TOKEN_PASS_DB")${NC}\n"
fi
while true; do
echo -e -n "  ${WHITE}New global password:${NC} "; read -r newpass
newpass="$(echo -n "$newpass" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
[ "$newpass" = "00" ] && return
if [ -z "$newpass" ]; then echo -e "${RED}  Error: password cannot be empty.${NC}\n"; continue; fi
if [[ "$newpass" =~ [[:space:]] ]]; then echo -e "${RED}  Error: password cannot contain spaces.${NC}\n"; continue; fi
break
done
echo "$newpass" > "$TOKEN_PASS_DB"
actualizados=0
if [ -s "$TOKEN_USERS_DB" ]; then
while IFS= read -r tu; do
[ -z "$tu" ] && continue
if id "$tu" >/dev/null 2>&1; then
if echo "$tu:$newpass" | chpasswd 2>/dev/null; then
actualizados=$((actualizados+1))
fi
else
sed -i "/^$tu$/d" "$TOKEN_USERS_DB" 2>/dev/null
fi
done < "$TOKEN_USERS_DB"
fi
clear
echo -e "${GREEN}  Global password updated.${NC}"
echo -e "  ${WHITE}Affected Token users:${NC} ${YELLOW}$actualizados${NC}"
pause_return
}
create_token_user() {
clear
m_encabezado "${BOLD}CREATE TOKEN USER${NC}"
echo -e "  ${YELLOW}(Enter 00 in any field to cancel and go back)${NC}\n"
if [ ! -s "$TOKEN_PASS_DB" ]; then
echo -e "  ${YELLOW}No global Token password has been configured yet.${NC}"
while true; do
echo -e -n "  ${WHITE}Set the global Token password:${NC} "; read -r initpass
initpass="$(echo -n "$initpass" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
[ "$initpass" = "00" ] && return
if [ -z "$initpass" ]; then echo -e "${RED}  Error: password cannot be empty.${NC}\n"; continue; fi
if [[ "$initpass" =~ [[:space:]] ]]; then echo -e "${RED}  Error: password cannot contain spaces.${NC}\n"; continue; fi
break
done
echo "$initpass" > "$TOKEN_PASS_DB"
echo ""
fi
token_pass="$(cat "$TOKEN_PASS_DB")"
while true; do
echo -e -n "  ${WHITE}Nombre:${NC} "; read -r user
user="$(echo -n "$user" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
[ "$user" = "00" ] && return
if [ -z "$user" ]; then echo -e "${RED}  Error: name cannot be empty.${NC}\n"; continue; fi
if ! [[ "$user" =~ ^[a-zA-Z_][a-zA-Z0-9_-]{0,31}$ ]]; then echo -e "${RED}  Error: invalid name (letters/numbers/hyphens only, no spaces).${NC}\n"; continue; fi
if id "$user" >/dev/null 2>&1; then echo -e "${RED}  Error: username '$user' already exists.${NC}\n"; continue; fi
break
done
while true; do
echo -e -n "  ${WHITE}Token (username for login):${NC} "; read -r token
token="$(echo -n "$token" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
[ "$token" = "00" ] && return
if [ -z "$token" ]; then echo -e "${RED}  Error: token cannot be empty.${NC}\n"; continue; fi
if ! [[ "$token" =~ ^[^[:space:]]{1,32}$ ]]; then echo -e "${RED}  Error: token cannot contain spaces (max. 32 characters).${NC}\n"; continue; fi
if id "$token" >/dev/null 2>&1; then echo -e "${RED}  Error: token '$token' already exists as a system user.${NC}\n"; continue; fi
break
done
while true; do
echo -e -n "  ${WHITE}Valid for (days):${NC} "; read -r days
days="$(echo -n "$days" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
[ "$days" = "00" ] && return
if ! [[ "$days" =~ ^[0-9]+$ ]] || [ "$days" -eq 0 ]; then echo -e "${RED}  Error: enter a number of days greater than 0.${NC}\n"; continue; fi
break
done
ua_err=$(useradd --badname -e "$(date -d "+$days days" +%Y-%m-%d)" -s /bin/false -M -c "$user" "$token" 2>&1 1>/dev/null)
if [ $? -ne 0 ]; then
echo -e "\n${RED}  Error: could not create user '$token'.${NC}"
echo -e "  ${YELLOW}Detalle:${NC} ${ua_err:-unknown}"
echo "$(date '+%F %T') create_token_user FAILED useradd user=$token :: ${ua_err:-unknown}" >> /var/log/tomtunnel-menu-errors.log
pause_return; return
fi
cp_err=$(echo "$token:$token_pass" | chpasswd 2>&1 1>/dev/null)
if [ $? -ne 0 ]; then
echo -e "\n${RED}  Error: Could not set the password. Removing incomplete account...${NC}"
echo -e "  ${YELLOW}Detalle:${NC} ${cp_err:-unknown}"
echo "$(date '+%F %T') create_token_user FAILED chpasswd user=$token :: ${cp_err:-unknown}" >> /var/log/tomtunnel-menu-errors.log
userdel -f "$token" 2>/dev/null
pause_return; return
fi
sed -i "/^$token /d" "$SSH_LIMIT_DB" 2>/dev/null
echo "$token 1" >> "$SSH_LIMIT_DB"
sed -i "/^$token$/d" "$TOKEN_USERS_DB" 2>/dev/null
echo "$token" >> "$TOKEN_USERS_DB"
IP=$(curl -s ipv4.icanhazip.com)
clear
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
echo -e "                ${BOLD}TOKEN USER CREATED SUCCESSFULLY${NC}"
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
echo -e "  ${BOLD}IP address${NC}      : ${YELLOW}$IP${NC}"
echo -e "  ${BOLD}Nombre${NC}            : ${YELLOW}$user${NC}"
echo -e "  ${BOLD}Token${NC}             : ${YELLOW}$token${NC}"
echo -e "  ${BOLD}Password (Token)${NC}: ${YELLOW}$token_pass${NC}"
echo -e "  ${BOLD}Expiration${NC}        : ${YELLOW}$(date -d "+$days days" +%Y-%m-%d)${NC}"
echo -e "  ${BOLD}Connection limit${NC} : ${YELLOW}1${NC}"
echo -e "  ${BOLD}BHTTP${NC}             : ${YELLOW}8180, 8280${NC}"
echo -e "  ${BOLD}HCR${NC}               : ${YELLOW}8780${NC}"
echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
pause_return
}
delete_user() {
if ! select_user "DELETE SSH USER"; then pause_return; return; fi
clear; echo -e "${RED}Warning: you are about to delete user: ${YELLOW}$SELECTED_USER${NC}"
echo -e -n " ${WHITE}Are you sure? [y/N]:${NC} "; read -r ans
if [[ "$ans" =~ ^[Yy]$ ]]; then
pkill -u "$SELECTED_USER" 2>/dev/null
if userdel -r -f "$SELECTED_USER" 2>/dev/null || userdel -f "$SELECTED_USER" 2>/dev/null; then
sed -i "/^$SELECTED_USER /d" "$SSH_LIMIT_DB" 2>/dev/null
sed -i "/^$SELECTED_USER$/d" "$TOKEN_USERS_DB" 2>/dev/null
echo -e "${GREEN}User $SELECTED_USER has been deleted.${NC}"
else
echo -e "${RED}Failed to delete $SELECTED_USER. Check for locked files.${NC}"
fi
fi
pause_return
}
extend_user() {
if ! select_user "EXTEND USER EXPIRY"; then pause_return; return; fi
clear; echo -e "Renewing account: ${YELLOW}$SELECTED_USER${NC}"
echo -e -n " ${WHITE}Enter the number of days to add:${NC} "; read -r days
if ! [[ "$days" =~ ^[0-9]+$ ]]; then echo -e "${RED}Invalid number format.${NC}"; pause_return; return; fi
current=$(chage -l "$SELECTED_USER" 2>/dev/null | awk -F": " '/Account expires/ {print $2}')
if [ "$current" = "never" ] || [ -z "$current" ]; then new_exp=$(date -d "+$days days" +%Y-%m-%d)
else new_exp=$(date -d "$current +$days days" +%Y-%m-%d); fi
chage -E "$new_exp" "$SELECTED_USER"
echo -e "${GREEN}Success!${NC} Account renewed.\nNueva Expiration date: ${YELLOW}$new_exp${NC}"
pause_return
}
online_users() {
clear
m_encabezado "${BOLD}ACTIVE SESSION MONITOR${NC}"
echo -e "${YELLOW}--- SSH LEGADO ---${NC}"
declare -A active_ssh
mapfile -t USERS < <(awk -F: '$3 >= 1000 && $1 != "nobody" && $1 != "systemd-network" && $1 != "messagebus" {print $1}' /etc/passwd 2>/dev/null)
for user in "${USERS[@]}"; do
ssh_count=$(ps -u "$user" 2>/dev/null | grep -c "sshd")
total=$ssh_count
if [ "$total" -gt 0 ]; then active_ssh["$user"]=$total; fi
done
if [ "${#active_ssh[@]}" -eq 0 ]; then
echo -e "  There are currently no legacy SSH users logged in.\n"
else
printf "  %-25s %-15s\n" "USERNAME" "ACTIVE SESSIONS"
echo -e "${CYAN}  ----------------------------------------------------------${NC}"
for user in "${!active_ssh[@]}"; do
if [ "${active_ssh[$user]}" -gt 1 ]; then
printf "  %-25s ${RED}%-15s (Multi-Login)${NC}\n" "$user" "${active_ssh[$user]}"
else
printf "  %-25s ${GREEN}%-15s${NC}\n" "$user" "${active_ssh[$user]}"
fi
done | sort
echo
fi
echo -e "${YELLOW}--- ACTIVE XRAY CORE SESSIONS (RECENT UNIQUE IPs) ---${NC}"
if grep -q '"loglevel": "warning"' /etc/xray/config.json 2>/dev/null; then
sed -i 's/"loglevel": "warning"/"loglevel": "info"/g' /etc/xray/config.json
systemctl restart xray 2>/dev/null
echo -e "  [System note] Xray logging is enabled. Reconnect users to view the logs.\n"
elif [ -f /var/log/xray/access.log ]; then
active_xray=$(tail -n 10000 /var/log/xray/access.log 2>/dev/null | grep "accepted" | awk '{ user=""; for(i=1;i<=NF;i++) if($i=="email:") user=$(i+1); if(user!="") { split($3, a, ":"); print user " " a[1] } }' | sort -u | awk '{print $1}' | uniq -c | sort -nr)
if [ -z "$active_xray" ]; then
echo -e "  No active Xray users found in recent logs.\n"
else
printf "  %-15s %-25s\n" "UNIQUE IPs" "USERNAME"
echo -e "${CYAN}  ----------------------------------------------------------${NC}"
while read -r count username; do
if [ -n "$username" ]; then
if [ "$count" -gt 1 ]; then
printf "  ${RED}%-15s${NC} %-25s ${RED}(Multi-IP)${NC}\n" "$count" "$username"
else
printf "  %-15s %-25s\n" "$count" "$username"
fi
fi
done <<< "$active_xray"
fi
else echo -e "  Xray access log not found.\n"; fi
pause_return
}
restart_service() {
local service_name="$1"
local display_name="$2"
echo -e "Reiniciando ${display_name}..."
systemctl restart $service_name 2>/dev/null || true
echo -e "${GREEN}✓ ${display_name} reiniciado.${NC}"
}
service_control_menu() {
while true; do
clear
m_top
m_titulo "${WHITE}${BOLD}SERVICE CONTROL${NC}"
m_sep
m_opcion "01" "Restart all services"
m_opcion "02" "Restart SSH"
m_opcion "03" "Restart Node WebSocket proxies"
m_opcion "04" "Restart Stunnel and Xray Core"
m_opcion "05" "Restart Squid Proxy and Nginx"
m_opcion "06" "Restart UDP core (SlowDNS / Hysteria / BadVPN)"
m_opcion "00" "${GRIS}Back${NC}"
m_bot
echo ""
echo -e -n "  ${WHITE}Select an option:${NC} "; read -r opt
case "$opt" in
1|01) restart_service "ssh stunnel4 sslh squid nginx server-sldns hysteria-server hysteria2-server badvpn ws-proxy@10080 ws-proxy@25 ws-proxy@2082 ws-proxy@2086 xray bhttp-server hcr-server" "All Services"; pause_return ;;
2|02) restart_service "ssh" "SSH"; pause_return ;;
3|03) restart_service "ws-proxy@10080 ws-proxy@25 ws-proxy@2082 ws-proxy@2086" "Node WebSocket Proxies"; pause_return ;;
4|04) restart_service "stunnel4 xray" "Stunnel & Xray Core"; pause_return ;;
5|05) restart_service "squid nginx" "Squid Proxy & Nginx"; pause_return ;;
6|06) restart_service "server-sldns hysteria-server hysteria2-server badvpn" "UDP Core Services"; pause_return ;;
0|00) break ;;
*) echo -e "${RED}Invalid option.${NC}"; sleep 1 ;;
esac
done
}
backup_snapshot() {
clear; local out="/root/tomtunnel_backup_$(date +%Y%m%d_%H%M%S).tar.gz"
echo -e "Packaging server configurations..."
tar -czf "$out" /etc/ssh /etc/stunnel /etc/squid /etc/hysteria /etc/hysteria2 /etc/tomtunnel /etc/systemd/system/ws-proxy@.service /etc/xray /etc/bhttp /etc/hcr 2>/dev/null
echo -e "\n${GREEN}✓ Backup created successfully!${NC}\nLocation: ${YELLOW}$out${NC}"
pause_return
}
restore_snapshot() {
clear
m_encabezado "${BOLD}RESTORE CONFIGURATION${NC}"
shopt -s nullglob
backups=(/root/tomtunnel_backup_*.tar.gz)
if [ ${#backups[@]} -eq 0 ]; then echo -e "${RED}  No backup files found in /root/.${NC}"; pause_return; return; fi
echo -e "  Respaldos Disponibles:\n"
for i in "${!backups[@]}"; do printf "  [${YELLOW}%02d${NC}] %s\n" $((i+1)) "$(basename "${backups[$i]}")"; done
echo -e "\n  [${YELLOW}00${NC}] Cancel\n"
echo -e -n "  ${WHITE}Select a backup to restore:${NC} "; read -r sel
if [[ "$sel" == "00" || "$sel" == "0" ]]; then return; fi
idx=$((sel-1))
if [ -n "${backups[$idx]}" ]; then
echo -e "\nRestaurando ${YELLOW}$(basename "${backups[$idx]}")${NC}..."
tar -xzf "${backups[$idx]}" -C /
systemctl daemon-reload; systemctl restart ssh stunnel4 sslh squid nginx server-sldns hysteria-server badvpn ws-proxy@10080 ws-proxy@25 ws-proxy@2082 ws-proxy@2086 xray bhttp-server hcr-server 2>/dev/null || true
echo -e "${GREEN}✓ Restore completed successfully!${NC}"
else echo -e "${RED}Invalid selection.${NC}"; fi
pause_return
}
utilities_menu() {
while true; do
clear
m_top
m_titulo "${WHITE}${BOLD}SYSTEM UTILITIES${NC}"
m_sep
m_opcion "1" "Enable native kernel BBR (fast and silent)"
m_opcion "2" "Check Netflix and streaming availability"
m_opcion "3" "CheckUser (check accounts via API)"
m_opcion "4" "SpeedTest By Ockla" 
m_opcion "5" "Change system DNS" 
m_opcion "6" "Enable Root Access" 
m_opcion "0" "${GRIS}Back${NC}"
m_bot
echo ""
echo -e -n "  ${WHITE}Select an option:${NC} "; read -r subopt
case "$subopt" in
1)
echo -e "\nEnabling native kernel BBR..."
sed -i '/net.core.default_qdisc/d' /etc/sysctl.conf
sed -i '/net.ipv4.tcp_congestion_control/d' /etc/sysctl.conf
echo "net.core.default_qdisc=fq" >> /etc/sysctl.conf
echo "net.ipv4.tcp_congestion_control=bbr" >> /etc/sysctl.conf
sysctl -p >/dev/null 2>&1
if [[ "$(sysctl net.ipv4.tcp_congestion_control 2>/dev/null)" == *"bbr"* ]]; then echo -e "${GREEN}✓ BBR enabled successfully!${NC}"
else echo -e "${RED}✖ Failed to enable BBR (the kernel may not support it).${NC}"; fi
pause_return
;;
2)
clear
echo -e "${YELLOW}Running regional restriction check (English)...${NC}\n"
bash <(curl -sL https://raw.githubusercontent.com/lmc999/RegionRestrictionCheck/main/check.sh) -E en
echo ""
pause_return
;;
3)
clear
if ! command -v check >/dev/null 2>&1; then
echo -e "${YELLOW}CheckUser is not installed. Installing...${NC}\n"
bash <(curl -sL https://raw.githubusercontent.com/DIGITALTOMACADEMI/CheckUser/main/install.sh)
clear
fi
check
;;
4)
Speedtest ;;
5)
ChangeDNS ;;
6) root_pass ;;
0) break ;;
*) echo -e "${RED}Invalid option.${NC}"; sleep 1 ;;
esac
done
}

root_acces () {
  sed -i '/PermitRootLogin/d' /etc/ssh/sshd_config
  echo 'PermitRootLogin yes' >> /etc/ssh/sshd_config
  sed -i '/PasswordAuthentication/d' /etc/ssh/sshd_config
  echo 'PasswordAuthentication yes' >> /etc/ssh/sshd_config
  systemctl restart ssh 2>/dev/null || service sshd restart 2>/dev/null
}

root_pass () {
  clear
  echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
  echo -e "${BOLD}                         ENABLE ROOT ACCESS${NC}"
  echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
  echo -e "${BOLD}This will enable SSH root login and change the root password.${NC}"
  echo -e "${BOLD}This password can be used to\n    access the VPS as the root user.${NC}"
  echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
  echo -ne " ${BOLD}Enable root access? [Y/N]: ${NC}"; read -r x
  if [[ "$x" =~ ^[Nn]$ ]]; then
    return 0
  fi
  echo -e "${GREEN}Enabling root access...${NC}"
  root_acces
  echo -e " ${BOLD}Root access enabled.${NC}"
  echo -ne "${BOLD}New password: ${NC}"
  read -rs pass
  echo
  (echo "$pass"; echo "$pass") | passwd root 2>/dev/null
  echo -e "${BOLD}Root password updated.${NC}"
  echo -e "${BOLD}Current password:${NC} ${GREEN}$pass${NC}"
  pause_return
}
ChangeDNS() {
    clear
    echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
    echo -e "${BOLD}                         CHANGE DNS${NC}"
    echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
    echo -e "${BOLD}DNS actuales:${NC}"
    if command -v resolvectl >/dev/null 2>&1; then
        resolvectl dns
    else
        grep nameserver /etc/resolv.conf 2>/dev/null
    fi
    echo
    read -rp "$(echo -e "${BOLD}DNS primario: ${NC}")" DNS1
    read -rp "$(echo -e "${BOLD}DNS secundario (opcional): ${NC}")" DNS2
    if [ -z "$DNS1" ]; then
        echo -e "${RED}Primary DNS is empty.${NC}"
        pause_return
        return 1
    fi

    if command -v resolvectl >/dev/null 2>&1; then
        INTERFACE=$(ip route | awk '/default/ {print $5; exit}')
        if [ -z "$INTERFACE" ]; then
            echo -e "${RED}Could not detect the network interface.${NC}"
            pause_return
            return 1
        fi
        if [ -n "$DNS2" ]; then
            resolvectl dns "$INTERFACE" "$DNS1" "$DNS2"
        else
            resolvectl dns "$INTERFACE" "$DNS1"
        fi
        resolvectl flush-caches
        echo -e "${GREEN}✓ DNS settings updated successfully.${NC}"
        echo -e "${GREEN}DNS configurados:${NC}"
        resolvectl dns "$INTERFACE"
    else
        {
            echo "nameserver $DNS1"
            [ -n "$DNS2" ] && echo "nameserver $DNS2"
        } > /etc/resolv.conf
        echo -e "${GREEN}✓ DNS settings updated successfully.${NC}"
        echo -e "${GREEN}DNS configurados:${NC}"
        grep nameserver /etc/resolv.conf
    fi
    echo
    pause_return
}
Speedtest() {
    if ! command -v speedtest >/dev/null 2>&1; then
        ARCH=$(dpkg --print-architecture)
        case "$ARCH" in
            amd64)
                PACKAGE="speedtest_1.2.0.84-1.ea6b6773cf_amd64.deb"
                ;;
            arm64)
                PACKAGE="speedtest_1.2.0.84-1.ea6b6773cf_arm64.deb"
                ;;
            armhf)
                PACKAGE="speedtest_1.2.0.84-1.ea6b6773cf_armhf.deb"
                ;;
            armel)
                PACKAGE="speedtest_1.2.0.84-1.ea6b6773cf_armel.deb"
                ;;
            i386)
                PACKAGE="speedtest_1.2.0.84-1.ea6b6773cf_i386.deb"
                ;;
            *)
                echo -e "${RED}Arquitectura no compatible: $ARCH${NC}"
                return 1
                ;;
        esac
        echo -e "${GREEN}Installing Speedtest for $ARCH...${NC}"
        cd /tmp || return 1
        URL="https://packagecloud.io/ookla/speedtest-cli/packages/debian/bookworm/$PACKAGE/download.deb"
        curl -fL -o speedtest.deb "$URL" || {
            echo -e "${RED}Could not download Speedtest.${NC}"
            return 1
        }
        dpkg -i speedtest.deb >/dev/null 2>&1 || {
            apt-get install -f -y >/dev/null 2>&1
            dpkg -i speedtest.deb >/dev/null 2>&1
        }
        rm -f speedtest.deb
        hash -r
        if ! command -v speedtest >/dev/null 2>&1; then
            echo -e "${RED}Error al instalar Speedtest.${NC}"
            return 1
        fi
        echo -e "${GREEN}Speedtest installed successfully.${NC}"
    fi

    clear
    echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
    echo -e "${BOLD}                         SPEEDTEST${NC}"
    echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
    echo ""

    if command -v jq >/dev/null 2>&1; then
        local dl=0 ul=0 url=""
        while IFS= read -r linea; do
            local tipo
            tipo=$(echo "$linea" | jq -r '.type' 2>/dev/null)
            case "$tipo" in
                download)
                    dl=$(echo "$linea" | jq -r '(.download.bandwidth*8/1000000)' 2>/dev/null)
                    printf "\r  ${CYAN}▼ Download:${NC} %6.2f Mbps   ${GRIS}▲ Upload:${NC} %6.2f Mbps" "$dl" "$ul"
                    ;;
                upload)
                    ul=$(echo "$linea" | jq -r '(.upload.bandwidth*8/1000000)' 2>/dev/null)
                    printf "\r  ${GRIS}▼ Download:${NC} %6.2f Mbps   ${CYAN}▲ Upload:${NC} %6.2f Mbps" "$dl" "$ul"
                    ;;
                result)
                    dl=$(echo "$linea" | jq -r '(.download.bandwidth*8/1000000)' 2>/dev/null)
                    ul=$(echo "$linea" | jq -r '(.upload.bandwidth*8/1000000)' 2>/dev/null)
                    url=$(echo "$linea" | jq -r '.result.url' 2>/dev/null)
                    ;;
            esac
        done < <(speedtest --accept-license --accept-gdpr --format=jsonl 2>/dev/null)
        echo ""
        echo ""
        echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
        printf "  ${WHITE}${BOLD}▼ Download:${NC} %.2f Mbps\n" "$dl"
        printf "  ${WHITE}${BOLD}▲ Upload:${NC} %.2f Mbps\n" "$ul"
        [ -n "$url" ] && [ "$url" != "null" ] && echo -e "  ${GRIS}Resultado:${NC} $url"
        echo -e "${GREEN}══════════════════════════════════════════════════════════════${NC}"
    else
        speedtest --accept-license --accept-gdpr 2>&1 | grep -Ei "Download|Upload|Result"
    fi
    pause_return
}
change_domain() {
clear
m_encabezado "${BOLD}CHANGE SERVER DOMAIN${NC}"
current_dom=$(cat /etc/tomtunnel/domain.txt 2>/dev/null || echo "No configurado")
current_cert=$(cat /etc/xray/cert_type 2>/dev/null || echo "unknown")
echo -e " Current domain/IP: ${YELLOW}$current_dom${NC}  (certificado: ${YELLOW}$current_cert${NC})\n"
echo -e -n " ${WHITE}Enter new domain or IP:${NC} "; read -r new_dom
new_dom="$(printf '%s' "$new_dom" | tr -d '[:space:]' | tr 'A-Z' 'a-z')"
new_dom="${new_dom#http://}"; new_dom="${new_dom#https://}"; new_dom="${new_dom#*@}"
new_dom="${new_dom%%/*}"; new_dom="${new_dom%%:*}"; new_dom="${new_dom%.}"
if [ -z "$new_dom" ]; then echo -e "\n${RED}Action cancelled.${NC}"; pause_return; return; fi
if [ "$new_dom" = "$current_dom" ]; then echo -e "\n${RED}This is the same domain/IP; no changes made.${NC}"; pause_return; return; fi
if ! [[ "$new_dom" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] && ! [[ "$new_dom" =~ ^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?(\.[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?)+$ ]]; then
echo -e "\n${RED}Invalid format. Use example.com or an IPv4 address.${NC}"; pause_return; return
fi
SERVER_IP=$(curl -4 -s --max-time 5 https://ipv4.icanhazip.com 2>/dev/null | tr -d '[:space:]')
[ -z "$SERVER_IP" ] && SERVER_IP=$(hostname -I | awk '{print $1}')
BK_CERT="/etc/xray/.bk-cert-$$"
mkdir -p "$BK_CERT" >/dev/null 2>&1
cp /etc/xray/xray.crt "$BK_CERT/" 2>/dev/null
cp /etc/xray/xray.key "$BK_CERT/" 2>/dev/null
cp /etc/xray/cert_type "$BK_CERT/" 2>/dev/null
restaurar_cert_anterior() {
cp "$BK_CERT/xray.crt" /etc/xray/xray.crt 2>/dev/null
cp "$BK_CERT/xray.key" /etc/xray/xray.key 2>/dev/null
cp "$BK_CERT/cert_type" /etc/xray/cert_type 2>/dev/null
cat /etc/xray/xray.key /etc/xray/xray.crt > /etc/stunnel/stunnel.pem 2>/dev/null
chmod 600 /etc/stunnel/stunnel.pem /etc/xray/xray.key 2>/dev/null
systemctl start xray haproxy nginx stunnel4 2>/dev/null || true
rm -rf "$BK_CERT" 2>/dev/null
}
par_cert_ok() {
local a b
a=$(openssl x509 -noout -pubkey -in /etc/xray/xray.crt 2>/dev/null)
b=$(openssl pkey -pubout -in /etc/xray/xray.key 2>/dev/null)
[ -n "$a" ] && [ "$a" = "$b" ]
}
if [[ "$new_dom" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
echo -e "\n${YELLOW}Generating a self-signed certificate for IP $new_dom...${NC}"
systemctl stop xray 2>/dev/null || true
openssl req -x509 -nodes -days 3650 -newkey rsa:2048 \
-keyout /etc/xray/xray.key \
-out /etc/xray/xray.crt \
-subj "/CN=${new_dom}/O=TOM_TUNNEL/C=US" > /dev/null 2>&1
echo "selfsigned" > /etc/xray/cert_type
rm -f /etc/cron.d/certbot-renew
NEW_CERT_TYPE="selfsigned"
else
echo -e "\n${YELLOW}Checking that $new_dom resuelva a $SERVER_IP...${NC}"
command -v dig >/dev/null 2>&1 || apt-get install -y dnsutils >/dev/null 2>&1
DOMAIN_IPS=$(dig +short A "$new_dom" @1.1.1.1 2>/dev/null | grep -E '^([0-9]{1,3}\.){3}[0-9]{1,3}$')
if [ -z "$DOMAIN_IPS" ] || ! printf '%s\n' "$DOMAIN_IPS" | grep -qx "$SERVER_IP"; then
echo -e "\n${RED}✗ ERROR: $new_dom no apunta a $SERVER_IP (resuelve a: $(printf '%s ' $DOMAIN_IPS)).${NC}"
echo -e "  Fix the A record (in Cloudflare, use 'DNS only'). No changes were made."
rm -rf "$BK_CERT" 2>/dev/null
pause_return; return
fi
echo -e "${GREEN}Domain verified. Releasing TCP port 80...${NC}"
command -v certbot >/dev/null 2>&1 || apt-get install -y certbot >/dev/null 2>&1
if ! liberar_puerto_80; then
  restaurar_servicios_80
  echo -e "\n${RED}Port 80 could not be released. Review the listener details above, then retry.${NC}"
  restaurar_cert_anterior
  pause_return; return
fi
echo -e "${GREEN}Requesting Let's Encrypt certificate...${NC}"
if ! certbot certonly --standalone --preferred-challenges http --non-interactive --agree-tos \
--keep-until-expiring --cert-name "$new_dom" -d "$new_dom" --email "admin@${new_dom}" >/dev/null 2>&1; then
if ! certbot certonly --standalone --preferred-challenges http --non-interactive --agree-tos \
--keep-until-expiring --cert-name "$new_dom" -d "$new_dom" --register-unsafely-without-email >/dev/null 2>&1; then
echo -e "\n${RED}✗ Certificate issuance failed. Check /var/log/letsencrypt/letsencrypt.log${NC}"
restaurar_servicios_80
restaurar_cert_anterior
pause_return; return
fi
fi
if [ ! -s "/etc/letsencrypt/live/${new_dom}/fullchain.pem" ]; then
echo -e "\n${RED}✗ Issued certificate not found. Check: certbot certificates${NC}"
restaurar_cert_anterior
pause_return; return
fi
restaurar_servicios_80
cp -L "/etc/letsencrypt/live/${new_dom}/fullchain.pem" /etc/xray/xray.crt
cp -L "/etc/letsencrypt/live/${new_dom}/privkey.pem" /etc/xray/xray.key
echo "letsencrypt" > /etc/xray/cert_type
NEW_CERT_TYPE="letsencrypt"
mkdir -p /etc/letsencrypt/renewal-hooks/pre /etc/letsencrypt/renewal-hooks/post /etc/letsencrypt/renewal-hooks/deploy > /dev/null 2>&1
cat <<'EOF_PRE' > /etc/letsencrypt/renewal-hooks/pre/tom-tunnel-stop.sh
#!/bin/bash
systemctl stop haproxy nginx xray 2>/dev/null || true
sleep 1
EOF_PRE
cat <<'EOF_POST' > /etc/letsencrypt/renewal-hooks/post/tom-tunnel-start.sh
#!/bin/bash
systemctl start xray haproxy nginx 2>/dev/null || true
EOF_POST
cat <<'EOF_RENEW' > /etc/letsencrypt/renewal-hooks/deploy/tom-tunnel.sh
#!/bin/bash
set -e
for domain in $RENEWED_DOMAINS; do
install -m 644 "/etc/letsencrypt/live/$domain/fullchain.pem" /etc/xray/xray.crt
install -m 600 "/etc/letsencrypt/live/$domain/privkey.pem" /etc/xray/xray.key
cat "/etc/letsencrypt/live/$domain/privkey.pem" "/etc/letsencrypt/live/$domain/fullchain.pem" > /etc/stunnel/stunnel.pem
chmod 600 /etc/stunnel/stunnel.pem
systemctl restart xray stunnel4 2>/dev/null || true
systemctl restart hysteria2-server 2>/dev/null || true
break
done
EOF_RENEW
chmod +x /etc/letsencrypt/renewal-hooks/pre/tom-tunnel-stop.sh /etc/letsencrypt/renewal-hooks/post/tom-tunnel-start.sh /etc/letsencrypt/renewal-hooks/deploy/tom-tunnel.sh > /dev/null 2>&1
echo "17 3 * * * root certbot renew --quiet" > /etc/cron.d/certbot-renew
chmod 644 /etc/cron.d/certbot-renew > /dev/null 2>&1
fi
chmod 644 /etc/xray/xray.crt > /dev/null 2>&1
chmod 600 /etc/xray/xray.key > /dev/null 2>&1
if ! par_cert_ok; then
echo -e "\n${RED}✗ The certificate and private key do not match. Restoring the previous pair.${NC}"
restaurar_cert_anterior
pause_return; return
fi
cat /etc/xray/xray.key /etc/xray/xray.crt > /etc/stunnel/stunnel.pem 2>/dev/null
chmod 600 /etc/stunnel/stunnel.pem > /dev/null 2>&1
chown root:root /etc/stunnel/stunnel.pem > /dev/null 2>&1
if ! /usr/local/bin/xray run -test -config /etc/xray/config.json >/dev/null 2>&1; then
echo -e "\n${RED}✗ Xray could not validate the configuration with the new certificate. Restoring the previous certificate.${NC}"
restaurar_cert_anterior
pause_return; return
fi
echo "$new_dom" > /etc/tomtunnel/domain.txt
DOMAIN="$new_dom"
if [ "$NEW_CERT_TYPE" = "letsencrypt" ]; then INSECURE_PARAM=""; else INSECURE_PARAM="&allowInsecure=1"; fi
systemctl restart xray stunnel4 2>/dev/null || true
systemctl start haproxy 2>/dev/null || true
systemctl start sslh 2>/dev/null || true
systemctl restart nginx 2>/dev/null || true
systemctl restart hysteria2-server 2>/dev/null || true
rm -rf "$BK_CERT" 2>/dev/null
if systemctl is-active --quiet xray; then
echo -e "\n${GREEN}✓ Domain actualizado a: $new_dom${NC}"
echo -e "${GREEN}✓ Certificate regenerated (${NEW_CERT_TYPE}) and services restarted.${NC}"
else
echo -e "\n${RED}✗ Xray did not become active. Check: journalctl -u xray -n 40${NC}"
fi
echo -e "${YELLOW}Note: previously shared VLESS/VMess/Trojan links used the old domain/certificate${NC}"
echo -e "${YELLOW}previous certificate. Generate new links from the Xray menu (option 4, Show Links).${NC}"
pause_return
}
change_slowdns() {
clear
m_encabezado "${BOLD}CHANGE SLOWDNS NAMESERVER${NC}"
svc_file="/etc/systemd/system/server-sldns.service"
if [ ! -f "$svc_file" ]; then echo -e "${RED}SlowDNS service file not found.${NC}"; pause_return; return; fi
current_ns=$(grep 'ExecStart=' "$svc_file" | sed 's/.*server\.key \([^ ]*\) .*/\1/')
echo -e " Current nameserver: ${YELLOW}$current_ns${NC}\n"
echo -e -n " ${WHITE}Enter new nameserver (e.g. ns1.example.com):${NC} "; read -r new_ns
if [ -n "$new_ns" ] && [ "$new_ns" != "$current_ns" ]; then
sed -i "s/$current_ns/$new_ns/g" "$svc_file" > /dev/null 2>&1
systemctl daemon-reload; systemctl restart server-sldns > /dev/null 2>&1
echo -e "\n${GREEN}✓ SlowDNS nameserver updated to: $new_ns${NC}"
else echo -e "\n${RED}Action cancelled or the same NS was entered.${NC}"; fi
pause_return
}
change_status() {
clear
m_encabezado "${BOLD}CHANGE STATUS MESSAGE (WS)${NC}"
proxy_file="/etc/socksproxy/proxy.js"
if [ ! -f "$proxy_file" ]; then echo -e "${RED}proxy.js file not found.${NC}"; pause_return; return; fi
line_num=$(grep -n "clientSocket.write('HTTP/1.1 101" "$proxy_file" | head -n1 | cut -d: -f1)
if [ -z "$line_num" ]; then echo -e "${RED}Status line not found in proxy.js.${NC}"; pause_return; return; fi
current_status=$(sed -n "${line_num}p" "$proxy_file" | sed 's/^[[:space:]]*//')
echo -e " Current line:\n ${YELLOW}${current_status}${NC}\n"
echo -e " Enter the complete message (plain text or HTML):"
echo -e " (ej: <font color=\"red\">Mi Texto</font> <b>Extra</b>)."
echo -e " Note: do not use single quotes (') in the message.\n"
echo -e -n " ${WHITE}New status message:${NC} "; read -r new_status
if [ -n "$new_status" ]; then
esc_msg=$(printf '%s' "$new_status" | sed "s/'/’/g")
awk -v ln="$line_num" -v msg="$esc_msg" 'NR==ln{printf "            clientSocket.write(%cHTTP/1.1 101 %s\\r\\n\\r\\n%c);\n", 39, msg, 39; next} {print}' "$proxy_file" > "${proxy_file}.tmp" && mv "${proxy_file}.tmp" "$proxy_file"
for u in $(systemctl list-units --all --type=service --no-legend 'ws-proxy@*' 2>/dev/null | awk '{print $1}'); do systemctl restart "$u"; done
echo -e "\n${GREEN}✓ Status message updated.${NC}"
else echo -e "\n${RED}Action cancelled.${NC}"; fi
pause_return
}
change_banner() {
clear
m_encabezado "${BOLD}EDITAR BANNER (SSH / STUNNEL)${NC}"
echo -e " The banner will open in nano so you can edit it."
echo -e " Save with ${YELLOW}CTRL+O${NC} + ENTER y sal con ${YELLOW}CTRL+X${NC}.\n"
echo -e -n " ${WHITE}Press ENTER to continue or enter 0 to cancel:${NC} "; read -r conf
if [ "$conf" = "0" ]; then echo -e "\n${RED}Action cancelled.${NC}"; pause_return; return; fi
nano /etc/zorro-luffy
systemctl restart ssh stunnel4 2>/dev/null
echo -e "\n${GREEN}✓ Banner updated and services restarted.${NC}"
pause_return
}
advanced_menu() {
while true; do
clear
m_top
m_titulo "${WHITE}${BOLD}ADVANCED SETTINGS${NC}"
m_sep
m_opcion "01" "View raw Hysteria JSON"
m_opcion "02" "View service logs (journalctl)"
m_opcion "03" "Change server domain/IP"
m_opcion "04" "Change SlowDNS nameserver (NS)"
m_fila "${WHITE}[${RED}05${WHITE}]${NC} ${RED}Uninstall the entire script (danger)${NC}"
m_opcion "06" "Change status message (WS, HTML/plain text)"
m_opcion "07" "Editar banner (SSH / Stunnel)"
m_opcion "08" "Restart UDP core (SlowDNS/Hysteria/ZiVPN/UDP-Custom)"
m_opcion "00" "${GRIS}Back${NC}"
m_bot
echo ""
echo -e -n "  ${WHITE}Select an option:${NC} "; read -r opt
case "$opt" in
1|01) clear; cat /etc/hysteria/config.json 2>/dev/null || echo "Not found."; pause_return ;;
2|02)
clear; echo -e "[1] SSH  [2] WS-Proxies  [3] Hysteria  [4] Stunnel  [5] SlowDNS  [6] Xray  [7] Hysteria 2\n"
echo -e -n " ${WHITE}Select a log:${NC} "; read -r lopt
case "$lopt" in
1) journalctl -u ssh -n 50 --no-pager ;;
2) journalctl -u ws-proxy@10080 -n 50 --no-pager ;;
3) journalctl -u hysteria-server -n 50 --no-pager ;;
4) journalctl -u stunnel4 -n 50 --no-pager ;;
5) journalctl -u server-sldns -n 50 --no-pager ;;
6) journalctl -u xray -n 50 --no-pager ;;
7) journalctl -u hysteria2-server -n 50 --no-pager ;;
esac; pause_return ;;
3|03) change_domain ;;
4|04) change_slowdns ;;
6|06) change_status ;;
7|07) change_banner ;;
8|08) restart_service "server-sldns hysteria-server hysteria2-server badvpn udp-custom zivpn" "UDP Core Services"; pause_return ;;
5|05) remove_script ;;
0|00) break ;;
esac
done
}
remove_script() {
clear
echo -e "${RED}══════════════════════════════════════════════════════════════${NC}"
echo -e "                     ${BOLD}COMPLETE UNINSTALLATION${NC}"
echo -e "${RED}══════════════════════════════════════════════════════════════${NC}"
echo -e -n "  ${WHITE}Are you absolutely sure? [y/N]:${NC} "; read -r ans
if [[ "$ans" =~ ^[Yy]$ ]]; then
echo -e "\n  ${YELLOW}▸${NC} ${GRIS}Stopping services...${NC}"
systemctl stop ws-proxy@* server-sldns badvpn hysteria-server hysteria2-server sslh stunnel4 squid nginx xray bhttp-server hcr-server 2>/dev/null || true
systemctl disable ws-proxy@* server-sldns badvpn hysteria-server hysteria2-server xray bhttp-server hcr-server 2>/dev/null || true
echo -e "  ${YELLOW}▸${NC} ${GRIS}Eliminando archivos...${NC}"
rm -f /etc/systemd/system/ws-proxy@.service /etc/systemd/system/server-sldns.service /etc/systemd/system/badvpn.service /etc/systemd/system/xray.service /etc/systemd/system/hysteria2-server.service /etc/systemd/system/bhttp-server.service /etc/systemd/system/hcr-server.service
rm -f /etc/cron.d/service-checker /etc/cron.d/logrotate /etc/cron.d/xray-expiry /etc/cron.d/hysteria-expiry /etc/cron.d/hysteria2-expiry /etc/sysctl.d/99-freenet-tuning.conf /etc/security/limits.d/99-freenet.conf
rm -rf /etc/tomtunnel /etc/slowdns /etc/socksproxy /etc/xray /etc/hysteria /etc/hysteria2 /etc/bhttp /etc/hcr /usr/local/bin/hysteria2 /usr/local/libexec/hysteria2-auth /usr/local/bin/menu /usr/bin/menu /usr/bin/Menu
systemctl daemon-reload; sysctl --system >/dev/null 2>&1 || true
echo -e "${GREEN}✓ Uninstallation completed.${NC}"
else echo -e "  ${GRIS}Cancelled.${NC}"; fi
pause_return
}
draw_item() { printf "${ACC}║${NC}  ${WHITE}[${YELLOW}%s${WHITE}]${NC} %-56s${ACC}║${NC}\n" "$1" "$2"; }
draw_header() {
local os_name os_ver os arch cores ip hora estado ram cpu buf dom
os_name=$(. /etc/os-release 2>/dev/null; echo "${ID:-UNKNOWN}" | tr '[:lower:]' '[:upper:]')
os_ver=$(. /etc/os-release 2>/dev/null; echo "${VERSION_ID:-}")
os="${os_name} ${os_ver}"
arch=$(uname -m)
cores=$(cpu_count)
ip=$(server_ip)
hora=$(date '+%H:%M %Z')
estado=$(server_status)
ram=$(ram_percent)
cpu=$(cpu_percent)
buf=$(buffer_mem)
dom="${DOMAIN:-$ip}"
m_top
m_titulo "${WHITE}${BOLD}H E X   A U T O${NC}${GRIS}   ·   By DIGITALTOMACADEMI${NC}"
m_sep
m_fila "$(printf "${GRIS}%s${NC}${WHITE}%s${NC}${GRIS}%s${NC}${WHITE}%s${NC}${GRIS}%s${NC}${WHITE}%s${NC}" \
"$(m_pad "SO" 7)" "$(m_pad "$os" 18)" "$(m_pad "ARQ" 6)" "$(m_pad "$arch" 10)" "$(m_pad "CPU" 6)" "$cores")"
m_fila "$(printf "${GRIS}%s${NC}${WHITE}%s${NC}${GRIS}%s${NC}${WHITE}%s${NC}" \
"$(m_pad "IP" 7)" "$(m_pad "$ip" 18)" "$(m_pad "HORA" 6)" "$hora")"
m_fila "$(printf "${GRIS}%s${NC}${WHITE}%s${NC}" "$(m_pad "HOST" 7)" "$dom")"
m_fila "$(printf "${GRIS}%s${NC}%s" "$(m_pad "STATUS" 7)" "$estado")"
m_sep
m_titulo "${WHITE}${BOLD}ACTIVE SERVICE PORTS${NC}"
m_par "SSH"          "22, 299"        "System-DNS"  "53"
m_par "WEB-Nginx"    "85"             "SSL"         "443"
m_par "SSL/PYTHON"   "443"            "Squid"       "3128, 8000"
m_par "WS/PYTHON"    "80, 8080, 8880" "BadVPN"      "7300"
m_par "WS/PYTHON"    "2082, 2086, 25" "XRAY NTLS"   "80, 8080, 8880"
m_par "XRAY TLS"     "443"            "SlowDNS"     "53"
m_par "BHTTP"        "8180, 8280"     "SOCKS"       "127.0.0.1:1080"
m_par "HCR"          "8780"           "Hysteria 1"  "20000-50000"
m_par "Hysteria 2"   "36713/UDP"      ""            ""
m_par "UDP Custom"   "1-65535"        ""            ""
m_par "ZiVPN"        "6000-19999"     ""            ""
m_sep
m_fila "$(printf "${GRIS}%s${NC}${YELLOW}%s${NC}${GRIS}%s${NC}${YELLOW}%s${NC}${GRIS}%s${NC}${YELLOW}%s${NC}" \
"$(m_pad "RAM" 7)" "$(m_pad "$ram" 13)" "$(m_pad "CPU" 6)" "$(m_pad "$cpu" 12)" "$(m_pad "BUFFER" 8)" "$buf")"
m_bot
}
while true; do
clear; draw_header; echo
m_top
m_titulo "${WHITE}${BOLD}MAIN MENU${NC}"
m_sep
m_opcion2 "01" "SSH Accounts (Legacy)"     "02" "Xray Accounts (V2Ray)"
m_opcion2 "03" "Hysteria Accounts (UDP)"   "04" "Hysteria 2 Accounts (UDP)"
m_opcion2 "05" "ZiVPN Accounts (UDP)"      "06" "Active Connections"
m_opcion2 "07" "Service Control"     "08" "Backup and Restore"
m_opcion2 "09" "Utilities (BBR/Netflix)" "10" "Advanced Settings"
m_opcion2 "11" "Reboot Server"       "12" "BHTTP Management"
m_opcion "13" "HCR Management"
m_opcion "00" "${GRIS}Exit${NC}"
m_bot
echo ""
echo -e -n "  ${BG_SEL} ► ${NC} ${ACC3}Select an option:${NC} "
read -r opt
case "$opt" in
1|01)
while true; do
clear
m_top
m_titulo "${WHITE}${BOLD}SSH ACCOUNT MANAGEMENT${NC}"
m_sep
m_opcion "1" "Create SSH user"
m_opcion "2" "Renew account"
m_opcion "3" "Delete SSH user"
m_opcion "4" "List all accounts"
m_opcion "5" "Create Token user"
m_opcion "6" "Global password (Token)"
m_opcion "0" "${GRIS}Back${NC}"
m_bot
echo -e -n "  ${BG_SEL} ► ${NC} "; read -r sub
case "$sub" in 1) create_user;; 2) extend_user;; 3) delete_user;; 4) clear; i=1; while IFS= read -r u; do echo "$i. $(display_name_for_user "$u")"; i=$((i+1)); done < <(list_real_users); pause_return;; 5) create_token_user;; 6) set_token_password;; 0) break;; esac
done ;;
2|02)
while true; do
clear
m_top
m_titulo "${WHITE}${BOLD}XRAY ACCOUNT MANAGEMENT${NC}"
m_sep
m_opcion "1" "Add Xray account"
m_opcion "2" "Renew Xray account"
m_opcion "3" "Delete Xray account"
m_opcion "4" "Show configuration links"
m_opcion "5" "Force removal of expired accounts"
m_opcion "6" "Update Xray Core version"
m_opcion "0" "${GRIS}Back${NC}"
m_bot
echo -e -n "  ${BG_SEL} ► ${NC} "; read -r sub
case "$sub" in 1) add_xray;; 2) renew_xray;; 3) del_xray;; 4) show_xray;; 5) /usr/local/bin/exp-check; echo "Expired Xray users removed."; pause_return;; 6) systemctl stop xray; XRAY_VER="v26.5.9"; echo "Reinstalling Xray Core ${XRAY_VER}..."; wget -qO /tmp/xray.zip "https://github.com/XTLS/Xray-core/releases/download/${XRAY_VER}/Xray-linux-64.zip"; unzip -q -o /tmp/xray.zip -d /tmp/xray/ && mv -f /tmp/xray/xray /usr/local/bin/xray; systemctl start xray; echo -e "${GREEN}✓ ¡Xray Restaurado a ${XRAY_VER}!${NC}"; pause_return;; 0) break;; esac
done ;;
3|03)
while true; do
clear
m_top
m_titulo "${WHITE}${BOLD}HYSTERIA ACCOUNT MANAGEMENT${NC}"
m_sep
m_opcion "1" "Add Hysteria account"
m_opcion "2" "Renew Hysteria account"
m_opcion "3" "Delete Hysteria account"
m_opcion "4" "List all accounts"
m_opcion "5" "Edit upload/download speeds"
m_opcion "6" "Change obfuscation"
m_opcion "0" "${GRIS}Back${NC}"
m_bot
echo -e -n "  ${BG_SEL} ► ${NC} "; read -r sub
case "$sub" in 1) add_hysteria;; 2) extend_hysteria;; 3) del_hysteria;; 4) list_hysteria;; 5) speed_hysteria;; 6) change_obfs_hysteria;; 0) break;; esac
done ;;
4|04)
while true; do
clear
m_top
m_titulo "${WHITE}${BOLD}HYSTERIA 2 ACCOUNT MANAGEMENT${NC}"
m_sep
m_opcion "1" "Add Hysteria 2 account"
m_opcion "2" "Renew Hysteria 2 account"
m_opcion "3" "Delete Hysteria 2 account"
m_opcion "4" "List all accounts"
m_opcion "5" "Show account link"
m_opcion "0" "${GRIS}Back${NC}"
m_bot
echo -e -n "  ${BG_SEL} ► ${NC} "; read -r sub
case "$sub" in 1) add_hysteria2;; 2) extend_hysteria2;; 3) del_hysteria2;; 4) list_hysteria2;; 5) show_hysteria2;; 0) break;; esac
done ;;
5|05)
while true; do
clear
m_top
m_titulo "${WHITE}${BOLD}ZIVPN ACCOUNT MANAGEMENT${NC}"
m_sep
m_opcion "1" "Add ZiVPN account"
m_opcion "2" "Renew ZiVPN account"
m_opcion "3" "Delete ZiVPN account"
m_opcion "4" "List all accounts"
m_opcion "5" "Activate account"
m_opcion "6" "Deactivate account"
m_opcion "0" "${GRIS}Back${NC}"
m_bot
echo -e -n "  ${BG_SEL} ► ${NC} "; read -r sub
case "$sub" in 1) add_zivpn;; 2) extend_zivpn;; 3) del_zivpn;; 4) list_zivpn;; 5) activar_zivpn;; 6) desactivar_zivpn;; 0) break;; esac
done ;;
6|06) online_users ;;
7|07) service_control_menu ;;
8|08)
clear
m_top
m_titulo "${WHITE}${BOLD}BACKUP AND RESTORE${NC}"
m_sep
m_opcion "1" "Back up system configurations"
m_opcion "2" "Restore from backup"
m_opcion "0" "${GRIS}Back${NC}"
m_bot
echo ""
echo -e -n "  ${BG_SEL} ► ${NC} ${ACC3}Select an option:${NC} "; read -r subopt
case "$subopt" in 1) backup_snapshot;; 2) restore_snapshot;; esac ;;
9|09) utilities_menu ;;
10) advanced_menu ;;
11) clear; echo -e -n " ${WHITE}Reboot the server now? [y/N]:${NC} "; read -r ans; [[ "$ans" =~ ^[Yy]$ ]] && reboot ;;
12)
BHTTP_UNIT="bhttp-server.service"
BHTTP_BIN="/etc/bhttp/bin/bhttp-server"
BHTTP_SYSCTL="/etc/sysctl.d/bhttp-performance.conf"
BHTTP_BK_DIR="/var/backups/bhttp-tom"
while true; do
clear
m_top
m_titulo "${WHITE}${BOLD}BHTTP MANAGEMENT${NC}"
m_sep
bh_port=$(grep -oE -- '--port [0-9]+' /etc/systemd/system/$BHTTP_UNIT 2>/dev/null | awk '{print $2}')
bh_backend=$(grep -oE -- '--backend-port [0-9]+' /etc/systemd/system/$BHTTP_UNIT 2>/dev/null | awk '{print $2}')
bh_sessions=$(grep -oE -- '--max-sessions [0-9]+' /etc/systemd/system/$BHTTP_UNIT 2>/dev/null | awk '{print $2}')
bh_state=$(systemctl is-active $BHTTP_UNIT 2>/dev/null || echo "inactive")
m_fila "  Port: ${YELLOW}${bh_port:-N/D}${NC}  Backend SSH: ${YELLOW}${bh_backend:-N/D}${NC}  Sesiones: ${YELLOW}${bh_sessions:-N/D}${NC}  Status: ${YELLOW}${bh_state}${NC}"
m_sep
m_opcion "1" "Change BHTTP port"
m_opcion "2" "Change SSH backend port"
m_opcion "3" "Set maximum sessions"
m_opcion "4" "Ver logs (journalctl)"
m_opcion "5" "Autoprueba (self-test + backend + listener)"
m_opcion "6" "Rollback al motor anterior"
m_opcion "7" "Restart BHTTP"
m_opcion "0" "${GRIS}Back${NC}"
m_bot
echo ""
echo -e -n "  ${BG_SEL} ► ${NC} ${ACC3}Select an option:${NC} "; read -r bhopt
case "$bhopt" in
1)
read -rp "$(echo -e "${BOLD}New BHTTP port: ${NC}")" newport
if [[ "$newport" =~ ^[0-9]+$ ]] && [ "$newport" -ge 1 ] && [ "$newport" -le 65535 ]; then
    if ss -lntp 2>/dev/null | grep -q ":${newport}[[:space:]]"; then
        echo -e "${RED}✗ Port $newport is already in use.${NC}"
    else
        sed -i "s/--port [0-9]\+/--port $newport/" /etc/systemd/system/$BHTTP_UNIT
        iptables -C INPUT -p tcp --dport $newport -j ACCEPT 2>/dev/null || iptables -I INPUT -p tcp --dport $newport -j ACCEPT >/dev/null 2>&1
        command -v netfilter-persistent >/dev/null 2>&1 && netfilter-persistent save >/dev/null 2>&1
        systemctl daemon-reload; systemctl restart $BHTTP_UNIT
        echo -e "${GREEN}✓ Port BHTTP cambiado a $newport.${NC}"
    fi
else
    echo -e "${RED}✗ Invalid port.${NC}"
fi
pause_return ;;
2)
read -rp "$(echo -e "${BOLD}New SSH backend port: ${NC}")" newbackend
if [[ "$newbackend" =~ ^[0-9]+$ ]] && [ "$newbackend" -ge 1 ] && [ "$newbackend" -le 65535 ]; then
    sed -i "s/--backend-port [0-9]\+/--backend-port $newbackend/" /etc/systemd/system/$BHTTP_UNIT
    systemctl daemon-reload; systemctl restart $BHTTP_UNIT
    if ss -lnt 2>/dev/null | grep -q ":${newbackend}[[:space:]]"; then
        echo -e "${GREEN}✓ Backend SSH cambiado a $newbackend.${NC}"
    else
        echo -e "${YELLOW}⚠ Backend updated, but no SSH listener was detected on :$newbackend. Check it before testing the app.${NC}"
    fi
else
    echo -e "${RED}✗ Invalid port.${NC}"
fi
pause_return ;;
3)
read -rp "$(echo -e "${BOLD}Maximum simultaneous sessions (current: ${bh_sessions:-N/A}): ${NC}")" newsessions
if [[ "$newsessions" =~ ^[0-9]+$ ]] && [ "$newsessions" -ge 1 ] && [ "$newsessions" -le 32768 ]; then
    sed -i "s/--max-sessions [0-9]\+/--max-sessions $newsessions/" /etc/systemd/system/$BHTTP_UNIT
    systemctl daemon-reload; systemctl restart $BHTTP_UNIT
    echo -e "${GREEN}✓ Maximum sessions set to $newsessions.${NC}"
else
    echo -e "${RED}✗ Invalid value (1-32768).${NC}"
fi
pause_return ;;
4)
journalctl -u $BHTTP_UNIT -n 80 --no-pager
pause_return ;;
5)
echo -e "  ${BG_SEL} AUTOPRUEBA BHTTP ${NC}"
if [ -x "$BHTTP_BIN" ]; then
    "$BHTTP_BIN" --self-test && echo -e "${GREEN}✓ Self-test BHP1 PASS${NC}" || echo -e "${RED}✗ Self-test BHP1 FAIL${NC}"
else
    echo -e "${RED}✗ BHTTP binary not found at $BHTTP_BIN${NC}"
fi
if [ -n "$bh_backend" ] && ss -lnt 2>/dev/null | grep -q ":${bh_backend}[[:space:]]"; then
    echo -e "${GREEN}✓ SSH backend 127.0.0.1:$bh_backend PASS${NC}"
else
    echo -e "${RED}✗ SSH backend no escucha en :${bh_backend:-N/D}${NC}"
fi
if systemctl is-active --quiet $BHTTP_UNIT && [ -n "$bh_port" ] && ss -lnt 2>/dev/null | grep -q ":${bh_port}[[:space:]]"; then
    echo -e "${GREEN}✓ Listener :$bh_port + autostart PASS${NC}"
else
    echo -e "${RED}✗ Listener :${bh_port:-N/A} is not active/listening${NC}"
fi
pause_return ;;
6)
if [ -x "${BHTTP_BK_DIR}/engine.previous" ]; then
    read -rp "$(echo -e "${YELLOW}This restores the previous BHTTP engine. Type YES to confirm: ${NC}")" rbconfirm
    if [ "$rbconfirm" = "SI" ]; then
        systemctl stop $BHTTP_UNIT >/dev/null 2>&1 || true
        cp -a "${BHTTP_BK_DIR}/engine.previous" "$BHTTP_BIN"
        chmod 755 "$BHTTP_BIN"
        systemctl start $BHTTP_UNIT
        echo -e "${GREEN}✓ Motor BHTTP anterior restaurado.${NC}"
    else
        echo -e "  ${GRIS}Cancelled.${NC}"
    fi
else
    echo -e "${RED}✗ No previous engine backup found in ${BHTTP_BK_DIR}.${NC}"
fi
pause_return ;;
7)
systemctl restart $BHTTP_UNIT
sleep .5
systemctl is-active --quiet $BHTTP_UNIT && echo -e "${GREEN}✓ BHTTP restarted and active.${NC}" || echo -e "${RED}✗ BHTTP did not become active. Check: journalctl -u $BHTTP_UNIT${NC}"
pause_return ;;
0) break ;;
esac
done
;;
13)
HCR_UNIT="hcr-server.service"
HCR_BIN="/etc/hcr/bin/hcr-server"
HCR_BK_DIR="/var/backups/hcr-tom"
while true; do
clear
m_top
m_titulo "${WHITE}${BOLD}HCR MANAGEMENT${NC}"
m_sep
hcr_port=$(grep -oE -- '--listen :[0-9]+' /etc/systemd/system/$HCR_UNIT 2>/dev/null | grep -oE '[0-9]+')
hcr_target=$(grep -oE -- '--target [^ ]+' /etc/systemd/system/$HCR_UNIT 2>/dev/null | awk '{print $2}')
hcr_transport=$(grep -oE -- '--transport [a-z]+' /etc/systemd/system/$HCR_UNIT 2>/dev/null | awk '{print $2}')
hcr_state=$(systemctl is-active $HCR_UNIT 2>/dev/null || echo "inactive")
m_fila "  Port: ${YELLOW}${hcr_port:-N/D}${NC}  Destino: ${YELLOW}${hcr_target:-N/D}${NC}  Transporte: ${YELLOW}${hcr_transport:-N/D}${NC}  Status: ${YELLOW}${hcr_state}${NC}"
m_sep
m_opcion "1" "Change HCR port"
m_opcion "2" "Change destination (backend SSH)"
m_opcion "3" "Change transport (plain/tls/auto)"
m_opcion "4" "Ver logs (journalctl)"
m_opcion "5" "Autoprueba (binario + listener)"
m_opcion "6" "Rollback al motor anterior"
m_opcion "7" "Restart HCR"
m_opcion "0" "${GRIS}Back${NC}"
m_bot
echo ""
echo -e -n "  ${BG_SEL} ► ${NC} ${ACC3}Select an option:${NC} "; read -r hcropt
case "$hcropt" in
1)
read -rp "$(echo -e "${BOLD}Nuevo puerto HCR: ${NC}")" newport
if [[ "$newport" =~ ^[0-9]+$ ]] && [ "$newport" -ge 1 ] && [ "$newport" -le 65535 ]; then
    if ss -lntp 2>/dev/null | grep -q ":${newport}[[:space:]]"; then
        echo -e "${RED}✗ Port $newport is already in use.${NC}"
    else
        sed -i "s/--listen :[0-9]\+/--listen :$newport/" /etc/systemd/system/$HCR_UNIT
        iptables -C INPUT -p tcp --dport $newport -j ACCEPT 2>/dev/null || iptables -I INPUT -p tcp --dport $newport -j ACCEPT >/dev/null 2>&1
        command -v netfilter-persistent >/dev/null 2>&1 && netfilter-persistent save >/dev/null 2>&1
        systemctl daemon-reload; systemctl restart $HCR_UNIT
        echo -e "${GREEN}✓ Port HCR cambiado a $newport.${NC}"
    fi
else
    echo -e "${RED}✗ Invalid port.${NC}"
fi
pause_return ;;
2)
read -rp "$(echo -e "${BOLD}New destination (HOST:PORT, e.g. 127.0.0.1:22): ${NC}")" newtarget
if [[ "$newtarget" =~ ^[A-Za-z0-9.-]+:[0-9]+$ ]]; then
    sed -i "s|--target [^ ]\+|--target $newtarget|" /etc/systemd/system/$HCR_UNIT
    systemctl daemon-reload; systemctl restart $HCR_UNIT
    echo -e "${GREEN}✓ Destino cambiado a $newtarget.${NC}"
else
    echo -e "${RED}✗ Invalid destination. Use HOST:PORT.${NC}"
fi
pause_return ;;
3)
read -rp "$(echo -e "${BOLD}Transporte (plain/tls/auto): ${NC}")" newtransport
if [[ "$newtransport" == "plain" || "$newtransport" == "tls" || "$newtransport" == "auto" ]]; then
    sed -i "s/--transport [a-z]\+/--transport $newtransport/" /etc/systemd/system/$HCR_UNIT
    if [[ "$newtransport" != "plain" ]] && ! grep -q -- '--tls-cert' /etc/systemd/system/$HCR_UNIT; then
        sed -i "s|--transport $newtransport|--transport $newtransport --tls-cert /etc/xray/xray.crt --tls-key /etc/xray/xray.key|" /etc/systemd/system/$HCR_UNIT
    fi
    systemctl daemon-reload; systemctl restart $HCR_UNIT
    if systemctl is-active --quiet $HCR_UNIT; then
        echo -e "${GREEN}✓ Transporte cambiado a $newtransport.${NC}"
    else
        echo -e "${RED}✗ Service did not become active with transport $newtransport. Check: journalctl -u $HCR_UNIT${NC}"
    fi
else
    echo -e "${RED}✗ Invalid transport.${NC}"
fi
pause_return ;;
4)
journalctl -u $HCR_UNIT -n 80 --no-pager
pause_return ;;
5)
echo -e "  ${BG_SEL} AUTOPRUEBA HCR ${NC}"
if [ -x "$HCR_BIN" ]; then
    "$HCR_BIN" --help > /dev/null 2>&1 && echo -e "${GREEN}✓ Binario HCR responde${NC}" || echo -e "${RED}✗ Binario HCR no responde${NC}"
else
    echo -e "${RED}✗ HCR binary not found at $HCR_BIN${NC}"
fi
if [ -n "$hcr_port" ] && systemctl is-active --quiet $HCR_UNIT && ss -lnt 2>/dev/null | grep -q ":${hcr_port}[[:space:]]"; then
    echo -e "${GREEN}✓ Listener :$hcr_port + autostart PASS${NC}"
else
    echo -e "${RED}✗ Listener :${hcr_port:-N/A} is not active/listening${NC}"
fi
pause_return ;;
6)
if [ -x "${HCR_BK_DIR}/engine.previous" ]; then
    read -rp "$(echo -e "${YELLOW}This restores the previous HCR engine. Type YES to confirm: ${NC}")" rbconfirm
    if [ "$rbconfirm" = "SI" ]; then
        systemctl stop $HCR_UNIT >/dev/null 2>&1 || true
        cp -a "${HCR_BK_DIR}/engine.previous" "$HCR_BIN"
        chmod 755 "$HCR_BIN"
        systemctl start $HCR_UNIT
        echo -e "${GREEN}✓ Motor HCR anterior restaurado.${NC}"
    else
        echo -e "  ${GRIS}Cancelled.${NC}"
    fi
else
    echo -e "${RED}✗ No previous engine backup found in ${HCR_BK_DIR}.${NC}"
fi
pause_return ;;
7)
systemctl restart $HCR_UNIT
sleep .5
systemctl is-active --quiet $HCR_UNIT && echo -e "${GREEN}✓ HCR restarted and active.${NC}" || echo -e "${RED}✗ HCR did not become active. Check: journalctl -u $HCR_UNIT${NC}"
pause_return ;;
0) break ;;
esac
done
;;
0|00) clear; exit 0 ;;
esac
done
EOF_MENU
sed -i "s|DOMAIN_PLACEHOLDER|$DOMAIN|g" /usr/local/bin/menu > /dev/null 2>&1
chmod +x /usr/local/bin/menu > /dev/null 2>&1
cp /usr/local/bin/menu /usr/bin/menu > /dev/null 2>&1
cp /usr/local/bin/menu /usr/bin/Menu > /dev/null 2>&1
if [ "$USE_LETSENCRYPT" = true ]; then
mkdir -p /etc/letsencrypt/renewal-hooks/pre /etc/letsencrypt/renewal-hooks/post /etc/letsencrypt/renewal-hooks/deploy > /dev/null 2>&1
cat <<'EOF_PRE' > /etc/letsencrypt/renewal-hooks/pre/tom-tunnel-stop.sh
#!/bin/bash
systemctl stop haproxy nginx xray 2>/dev/null || true
sleep 1
EOF_PRE
cat <<'EOF_POST' > /etc/letsencrypt/renewal-hooks/post/tom-tunnel-start.sh
#!/bin/bash
systemctl start xray haproxy nginx 2>/dev/null || true
EOF_POST
cat <<'EOF_RENEW' > /etc/letsencrypt/renewal-hooks/deploy/tom-tunnel.sh
#!/bin/bash
set -e
for domain in $RENEWED_DOMAINS; do
install -m 644 "/etc/letsencrypt/live/$domain/fullchain.pem" /etc/xray/xray.crt
install -m 600 "/etc/letsencrypt/live/$domain/privkey.pem" /etc/xray/xray.key
cat "/etc/letsencrypt/live/$domain/privkey.pem" "/etc/letsencrypt/live/$domain/fullchain.pem" > /etc/stunnel/stunnel.pem
chmod 600 /etc/stunnel/stunnel.pem
systemctl restart xray stunnel4 2>/dev/null || true
systemctl restart hysteria2-server 2>/dev/null || true
break
done
EOF_RENEW
chmod +x /etc/letsencrypt/renewal-hooks/pre/tom-tunnel-stop.sh /etc/letsencrypt/renewal-hooks/post/tom-tunnel-start.sh /etc/letsencrypt/renewal-hooks/deploy/tom-tunnel.sh > /dev/null 2>&1
echo "17 3 * * * root certbot renew --quiet" > /etc/cron.d/certbot-renew
chmod 644 /etc/cron.d/certbot-renew > /dev/null 2>&1
fi
fase "Final verification"
chown -R www-data:www-data /home/vps/public_html > /dev/null 2>&1
servicio_estado() {
if systemctl is-active --quiet "$1" 2>/dev/null; then
printf "${OKC}● active${NC}"
else
printf "${RED}● inactive${NC}"
fi
}
esperar_descargas
rm -rf "$CACHE_DESCARGAS" > /dev/null 2>&1
TIEMPO_TOTAL="$(tiempo_transcurrido)"
clear
echo ""
titulo_ascii "TOM_TUNNEL"
echo ""
ui_top
ui_titulo "${WHITE}${BOLD}INSTALLATION COMPLETED${NC}"
ui_sep
ui_fila "${GRIS}Domain      ${NC} ${WHITE}${DOMAIN}${NC}"
ui_fila "${GRIS}Server IP  ${NC} ${WHITE}${IPADDR}${NC}"
ui_fila "${GRIS}Certificate  ${NC} ${WHITE}$(cat /etc/xray/cert_type 2>/dev/null || echo unknown)${NC}"
ui_fila "${GRIS}SlowDNS NS   ${NC} ${WHITE}${Nameserver}${NC}"
ui_fila "${GRIS}Obfs / clave ${NC} ${WHITE}${OBFS} / ${PASSWORD}${NC}"
ui_fila "${GRIS}Duration     ${NC} ${WHITE}${TIEMPO_TOTAL}${NC}   ${GRIS}log${NC} ${WHITE}${LOG_INSTALACION}${NC}"
ui_sep
ui_fila "${WHITE}${BOLD}Services${NC}"
ui_fila "  ${GRIS}SSH${NC} $(servicio_estado "$SSH_SERVICE")   ${GRIS}Xray${NC} $(servicio_estado xray)   ${GRIS}Stunnel${NC} $(servicio_estado "$STUNNEL_SERVICE")"
ui_fila "  ${GRIS}Nginx${NC} $(servicio_estado "$NGINX_SERVICE")   ${GRIS}Squid${NC} $(servicio_estado "$SQUID_SERVICE")   ${GRIS}SSLH${NC} $(servicio_estado "$SSLH_SERVICE")"
ui_fila "  ${GRIS}Hysteria 1${NC} $(servicio_estado hysteria-server)   ${GRIS}Hysteria 2${NC} $(servicio_estado hysteria2-server)"
ui_fila "  ${GRIS}SlowDNS${NC} $(servicio_estado server-sldns)   ${GRIS}ZiVPN${NC} $(servicio_estado zivpn)   ${GRIS}UDP${NC} $(servicio_estado udp-custom)"
ui_fila "  ${GRIS}BHTTP${NC} $(servicio_estado "bhttp-server") ($BHTTP_PORT1) Credits: @DarkZFull"
ui_fila "  ${GRIS}HCR${NC} $(servicio_estado "hcr-server") ($HCR_PORT1)"
ui_sep
ui_fila "${GRIS}Type${NC} ${YELLOW}${BOLD}menu${NC} ${GRIS}to open the administration panel.${NC}"
ui_bot
echo ""
history -c > /dev/null 2>&1; rm /root/full.sh 2>/dev/null || true
ui_aviso "It is recommended to reboot the server to apply all changes."
for i in {5..1}; do
printf "\r  ${ACC2}●${NC} ${GRIS}Finishing in${NC} ${WHITE}%s${NC}${GRIS}...${NC}\033[K" "$i"
sleep 1
done
printf "\r  ${OKC}✓${NC} ${WHITE}${BOLD}Ready.${NC}\033[K\n"
if [ "$REINICIAR_AL_FINAL" = "si" ]; then
ui_info "Rebooting now..."
sleep 1
reboot
else
ui_info "When you want to apply everything, run: ${WHITE}reboot${NC}"
fi
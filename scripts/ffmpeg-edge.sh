#!/usr/bin/env bash
set -euo pipefail

: "${RTSP_INPUT:?Set RTSP_INPUT to the camera RTSP URL}"
RTSP_OUTPUT="${RTSP_OUTPUT:-rtsp://127.0.0.1:8554/drone}"

# Percent-encode for RTSP userinfo (no Python: jrottenberg/ffmpeg image has no python3).
# RFC 3986 unreserved: ALPHA / DIGIT / "-" / "." / "_" / "~"
rtsp_percent_encode() {
  local s="$1" out= c i byte LC_ALL=C LANG=C
  for (( i = 0; i < ${#s}; i++ )); do
    c=${s:i:1}
    case "$c" in
      [a-zA-Z0-9._~-]) out+="$c" ;;
      *)
        for byte in $(printf '%s' "$c" | od -An -tuC -v | xargs); do
          [[ "$byte" =~ ^[0-9]+$ ]] || continue
          printf -v h '%%%02X' "$byte"
          out+="$h"
        done
        ;;
    esac
  done
  printf '%s' "$out"
}

# Optional RTSP_USER / RTSP_PASSWORD: many ONVIF cameras return 401 unless credentials are sent.
# If RTSP_INPUT already contains @ (user:pass@host), injection is skipped.
rtsp_effective_input() {
  local input="$1"
  local user="${RTSP_USER:-}"
  local pw="${RTSP_PASSWORD:-}"
  if [[ -z "$user" ]] || [[ "$input" == *"@"* ]]; then
    printf '%s' "$input"
    return
  fi
  if [[ "$input" != rtsp://* ]]; then
    printf '%s' "$input"
    return
  fi
  if [[ -z "$pw" && "${RTSP_ALLOW_EMPTY_PASSWORD:-0}" != "1" ]]; then
    echo "RTSP_USER is set but RTSP_PASSWORD is empty (got rtsp://${user}:@...)." >&2
    echo "Set RTSP_PASSWORD in .env , or set RTSP_ALLOW_EMPTY_PASSWORD=1 if the camera truly has no password." >&2
    exit 1
  fi
  local enc_u enc_p
  enc_u=$(rtsp_percent_encode "$user")
  enc_p=$(rtsp_percent_encode "$pw")
  if [[ -z "$enc_u" ]]; then
    echo "rtsp_effective_input: RTSP_USER set but encoding produced empty username" >&2
    exit 1
  fi
  printf 'rtsp://%s:%s@%s' "$enc_u" "$enc_p" "${input#rtsp://}"
}

RTSP_INPUT_EFFECTIVE=$(rtsp_effective_input "$RTSP_INPUT")

BITRATE="${BITRATE:-2500k}"
MAXRATE="${MAXRATE:-$BITRATE}"
BUFSIZE="${BUFSIZE:-5000k}"
GOP="${GOP:-30}"
KEYINT_MIN="${KEYINT_MIN:-30}"
PRESET="${PRESET:-veryfast}"
SCALE_FILTER="${SCALE_FILTER:-}"

VIDEO_FILTER_ARGS=()
if [[ -n "$SCALE_FILTER" ]]; then
  VIDEO_FILTER_ARGS=(-vf "$SCALE_FILTER")
fi

exec ffmpeg -hide_banner -loglevel info \
  -rtsp_transport tcp \
  -fflags nobuffer -flags low_delay \
  -i "$RTSP_INPUT_EFFECTIVE" \
  "${VIDEO_FILTER_ARGS[@]}" \
  -c:v libx264 -preset "$PRESET" -tune zerolatency \
  -b:v "$BITRATE" -maxrate "$MAXRATE" -bufsize "$BUFSIZE" \
  -g "$GOP" -keyint_min "$KEYINT_MIN" \
  -pix_fmt yuv420p \
  -map 0:v:0 -an \
  -f rtsp -rtsp_transport tcp "$RTSP_OUTPUT"

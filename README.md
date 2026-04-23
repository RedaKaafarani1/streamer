# Camera → WebRTC

RTSP source → FFmpeg → MediaMTX → browser at `http://127.0.0.1:8889/drone`.

## Requirements

Docker + `docker compose`. Host must reach `RTSP_INPUT`. Linux: if Docker socket is denied, use `sudo` or add your user to the `docker` group and re-login.

## Run

```bash
cp .env.example .env
# Edit .env: RTSP_INPUT, and RTSP_USER / RTSP_PASSWORD if auth is required (or rtsp://user:pass@... in RTSP_INPUT).
docker compose up -d
```

Viewer: **http://127.0.0.1:8889/drone** (or `http://<host-ip>:8889/drone`). RTSP (e.g. VLC): **rtsp://127.0.0.1:8554/drone**.

After changing `.env` or `scripts/ffmpeg-edge.sh`: `docker compose up -d --force-recreate ffmpeg-edge`. Logs: `docker compose logs -f ffmpeg-edge`.

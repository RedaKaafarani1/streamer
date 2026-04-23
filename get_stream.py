"""
Resolve ONVIF RTSP URLs from a camera (optional helper for discovering RTSP_INPUT).
This is only for my live home camera for testing purposes.
"""

import os
import sys

from onvif import ONVIFCamera


def main() -> None:
    host = os.environ.get("ONVIF_HOST", "192.168.1.45")
    port = int(os.environ.get("ONVIF_PORT", "8000"))
    user = os.environ.get("ONVIF_USER", "admin")
    password = os.environ.get("ONVIF_PASSWORD", "")
    if not password:
        print("Set ONVIF_PASSWORD (and optionally ONVIF_HOST, ONVIF_PORT, ONVIF_USER).", file=sys.stderr)
        sys.exit(1)

    camera = ONVIFCamera(host, port, user, password)
    media = camera.create_media_service()
    profiles = media.GetProfiles()

    for p in profiles:
        print("Profile:", p.Name, p.token)
        uri = media.GetStreamUri(
            {
                "StreamSetup": {"Stream": "RTP-Unicast", "Transport": {"Protocol": "RTSP"}},
                "ProfileToken": p.token,
            }
        )
        print("RTSP URL:", uri.Uri)


if __name__ == "__main__":
    main()

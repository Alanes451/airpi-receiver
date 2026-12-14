"""AirPi Receiver – shared helpers for the Python scripts."""
import json

FEATURES_FILE = "/var/lib/airpi/features.json"     # written by install.sh (what the user chose to install)
ALL_FEATURES = ("airplay", "spotify", "bluetooth")

# systemd units that belong to each optional component
FEATURE_UNITS = {
    "airplay": ["nqptp", "shairport-sync"],
    "spotify": ["raspotify"],
    "bluetooth": ["bluetooth", "bluealsa", "bluealsa-aplay", "airpi-bt-agent", "airpi-bt-idle", "airpi-bt-volume"],
}


def features():
    """{"airplay": bool, "spotify": bool, "bluetooth": bool} – everything enabled if the file is missing."""
    try:
        with open(FEATURES_FILE, encoding="utf-8") as f:
            data = json.load(f)
    except (OSError, ValueError):
        data = {}
    return {k: bool(data.get(k, True)) for k in ALL_FEATURES}

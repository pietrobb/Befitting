"""Nahrá AAB do Google Play ako koncept interného testu. Ostré vydanie sa odosiela v Play Console.

python tools/play_upload.py <kľúč servisného účtu.json> <súbor.aab> [kontaktný e-mail]

S e-mailom nahrá aj texty a obrázky záznamu v obchode.

Pozor: potvrdenie úpravy pošle na kontrolu aj všetko, čo v Publishing overview čaká na odoslanie.
Pred spustením tam nesmie ostať nič, čo ešte nemá ísť von.
"""

import json
import sys
from pathlib import Path

from google.oauth2 import service_account
from googleapiclient.discovery import build
from googleapiclient.http import MediaFileUpload

PACKAGE = "io.github.pietrobb.befitting"
ROOT = Path(__file__).resolve().parents[1]
NOTES = {
    "en-US": "• Four commentators to choose from, with hundreds of new lines in 26 languages\n"
    "• The food screen shows how much you can still eat today\n"
    "• The daily goal starts from a sedentary day and adds all recorded movement\n"
    "• Browsing past days also shows your weight on that day; tap it for a chart\n"
    "• Optional Bluetooth heart rate sensor\n"
    "• Fixed: age on New Year's Eve, and system buttons covering the edge in landscape",
}


def main(key, aab, email=None):
    credentials = service_account.Credentials.from_service_account_file(
        key, scopes=["https://www.googleapis.com/auth/androidpublisher"]
    )
    edits = build("androidpublisher", "v3", credentials=credentials, cache_discovery=False).edits()

    def start():
        return {"packageName": PACKAGE, "editId": edits.insert(packageName=PACKAGE, body={}).execute()["id"]}

    # Zvlášť, lebo na zostavu a na záznam v obchode treba v Play Console iné oprávnenie.
    edit = start()
    media = MediaFileUpload(aab, mimetype="application/octet-stream", chunksize=8 << 20, resumable=True)
    request, bundle = edits.bundles().upload(**edit, media_body=media), None
    while bundle is None:
        _, bundle = request.next_chunk()
    release = {
        "versionCodes": [str(bundle["versionCode"])],
        "status": "draft",
        "releaseNotes": [{"language": k, "text": v} for k, v in NOTES.items()],
    }
    edits.tracks().update(**edit, track="internal", body={"track": "internal", "releases": [release]}).execute()
    edits.commit(**edit).execute()
    print("zostava nahratá, verzia", bundle["versionCode"], bundle["sha256"], flush=True)
    if email is None:
        return

    edit = start()
    edits.details().update(
        **edit,
        body={
            "defaultLanguage": "en-US",
            "contactEmail": email,
            "contactWebsite": "https://github.com/pietrobb/Befitting",
        },
    ).execute()
    for path in sorted((ROOT / "store/listing").glob("*.json")):
        text = json.loads(path.read_text(encoding="utf-8"))
        language = text.pop("language")
        edits.listings().update(**edit, language=language, body=text).execute()

    images = {
        "icon": [ROOT / "store/android/icon-512.png"],
        "featureGraphic": [ROOT / "store/android/feature-graphic-1024x500.png"],
        # Google Play berie najviac osem snímok s pomerom strán presne 9 : 16.
        "phoneScreenshots": sorted((ROOT / "store/android/screenshots").glob("*.png")),
    }
    for kind, paths in images.items():
        edits.images().deleteall(**edit, language="en-US", imageType=kind).execute()
        for path in paths:
            media = MediaFileUpload(str(path), mimetype="image/png")
            edits.images().upload(**edit, language="en-US", imageType=kind, media_body=media).execute()

    edits.commit(**edit).execute()
    print("texty a obrázky nahraté")


if __name__ == "__main__":
    main(*sys.argv[1:])

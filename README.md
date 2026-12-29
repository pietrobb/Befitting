# Befitting

A personal food and movement diary. From what you eat and how your weight changes it works out how much energy you really burn, and explains why your weight is moving or standing still.

Your data stays on your phone. There is no Befitting server and no account.

**Status:** first public version for Android 8.0 and newer. An iPhone version is in progress on the `iphone` branch, not released yet.

## Install

Download an APK from [Releases](https://github.com/pietrobb/Befitting/releases/latest), open it on the phone and allow installing from that source.

- `befitting-…-play.apk` for phones with Google Play services. If you are not sure, take this one.
- `befitting-…-foss.apk` for phones without Google services.

## What it does

- **Food:** write or dictate a meal, take a photo of the plate or the label, scan a barcode, or enter it by hand. AI only recognises the food and the amounts, the app does the arithmetic.
- **Movement:** records walks by itself in the background, with distance, ascent and energy. Cycling and other sports start with a button.
- **Body:** weight, waist, and a daily note with sleep and mood.
- **Statistics:** measured daily expenditure from at least 14 days of records, always with its uncertainty, a weekly review, and a suggested new goal.
- **Your data:** encrypted backups, CSV and GPX export, 26 languages.

It is not a medical device and gives no diagnoses.

## What leaves the phone

| Where | What | When |
| --- | --- | --- |
| The AI provider you choose | text and photos of the meal with the location removed, its time, names of your own foods and recipes, your usual portions of the foods you mention, items of that meal you entered or removed; photos of a label you want read | only after you set up AI; with your own server the data goes only there |
| Open Food Facts | the barcode | when you scan a product |
| Open Food Facts | product data and photos of the packaging, your account there, a random installation ID | only for products you choose to share |
| Map and terrain sources | numbers of map tiles, so an approximate area | when you view a map, and after a walk on a phone without a barometer; can be turned off |

Weight, routes, sleep, mood and notes are never sent to the AI. Health Connect is off until you turn it on, and is only read.

## Build

You need Flutter 3.38.6 and the Android SDK.

```
cd app
flutter pub get
flutter build apk --release --flavor foss
```

- `foss` uses no Google services. Walking is recognised from the phone's sensors, barcodes are read by ZXing.
- `play` recognises walking through Google Play services and reads barcodes with ML Kit.

Without further settings a release build is signed with the local debug key. To sign it with your own, keep the keystore outside the repository and point to a properties file with `storeFile`, `storePassword`, `keyAlias` and `keyPassword`:

```
flutter build apk --release --flavor foss -P releaseKey=/path/to/key.properties
```

## Tests

```
cd packages/befitting_core && dart test
cd app && flutter test
cd app/android && ./gradlew :app:testFossDebugUnitTest :app:testPlayDebugUnitTest
```

The same tests run on GitHub after every push to `main`.

## Code

- `packages/befitting_core`: calculations, database, AI prompts and their checks, in plain Dart.
- `app`: screens in Flutter, movement tracking in Kotlin.
- The specification is in Slovak: [Befitting špecifikácia aplikácie na jedlo a pohyb.md](<Befitting špecifikácia aplikácie na jedlo a pohyb.md>).

## Data sources

- Basic foods: USDA FoodData Central, SR Legacy (public domain).
- Products: [Open Food Facts](https://world.openfoodfacts.org), Open Database License.
- Maps: [OpenFreeMap](https://openfreemap.org), © OpenMapTiles, data from OpenStreetMap.
- Terrain heights: Mapzen terrain tiles (EU-DEM, SRTM and others).
- Fonts: Bricolage Grotesque, Figtree and Playfair Display, SIL Open Font License.

## License

Copyright © 2026 Peter Bezemek.

[GNU General Public License v3.0](LICENSE). You may use, change and share the app; if you distribute a changed version, you must publish its source code under the same license. The data and fonts above keep their own licenses.

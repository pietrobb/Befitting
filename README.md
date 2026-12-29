# Befitting

**Know what you eat. Know what you burn. Without the chore.**

Befitting is a food and movement diary that counts both sides: the energy you eat and the energy you burn. Put them together with your weight and it shows what your body really uses, and why the scale is moving or standing still.

## Logging a meal takes seconds

Counting calories used to mean looking up every food and typing in every number. That is the boring part, and it is why most people give up. Here you pick whichever way is quickest:

- **Take a photo.** AI recognises what is on the plate and estimates the amounts. You check it and confirm.
- **Say it or type it.** "Two eggs, a slice of rye bread and coffee with milk" is enough.
- **Scan the barcode.** The values come from Open Food Facts. No AI needed.
- **Tap what you had before.** Two letters find it, with the amount from last time.

AI only names the food and the amounts. The app does the arithmetic, and nothing counts until you confirm it.

## Use the ChatGPT plan you already have

Sign in with your ChatGPT account and Befitting uses your plan. **No API key and no separate API bill.** A meal is one short request, and you decide in ChatGPT how much of your plan the app may use. Your plan has to allow use in other apps.

Prefer something else? Use your own key for Gemini, Claude, OpenAI or Groq, or a model running on your own computer. Without any AI, barcodes, search and manual entry still work.

## And it knows what you burn

- **Walks record themselves** in the background: route, distance, climb and energy. Cycling and other sports start with a button.
- **Your real daily burn** is measured from your own food and weight records, after at least 14 days, and always shown with its uncertainty. No guess from a table.
- **A weekly review** explains what happened with your weight and suggests a new goal.
- **A butler** comments on your day. Politely.

## Screenshots

| | | |
| --- | --- | --- |
| ![Food: the day against the goal, with the butler](docs/screenshots/1-food.png) | ![AI has recognised a meal and waits for confirmation](docs/screenshots/2-recognised.png) | ![Sign in with ChatGPT, no API key](docs/screenshots/3-chatgpt.png) |
| ![Ways to add a meal: text, dictation, photo, barcode](docs/screenshots/4-add-meal.png) | ![Search in everything eaten before](docs/screenshots/5-search.png) | ![Statistics: weight trend and real expenditure](docs/screenshots/6-statistics.png) |
| ![Activity: a six-kilometre walk recorded by itself](docs/screenshots/7-activity.png) | ![Map and details of the walk](docs/screenshots/8-map.png) | ![Dark mode](docs/screenshots/9-dark.png) |

The person, the meals and all the numbers are made up, including the AI answer. The paths are real: the loop is in the Kremnica Mountains in Slovakia.

## Your data stays yours

The diary is stored on your phone. There is no Befitting server, no account, no ads and no tracking. Before the first meal goes to an AI, the app tells you what will be sent and asks for your consent. [What leaves the phone](#what-leaves-the-phone) lists everything, and there is a [privacy policy](docs/privacy.md).

**Status:** public version for Android 8.0 and newer. An iPhone version is in progress on the `iphone` branch, not released yet.

## Install

Download an APK from [Releases](https://github.com/pietrobb/Befitting/releases/latest), open it on the phone and allow installing from that source.

- `befitting-…-play.apk` for phones with Google Play services. If you are not sure, take this one.
- `befitting-…-foss.apk` for phones without Google services.

## Also inside

- Weight, waist, and a daily note with sleep and mood.
- Favourite meals, your own foods and recipes, a home screen widget and dark mode.
- Sleep, heart rate, steps and weight from Health Connect, if you turn it on.
- Encrypted backups, CSV and GPX export.
- 26 languages, see [below](#languages).

It is not a medical device and gives no diagnoses.

## Languages

Bulgarian, Croatian, Czech, Danish, Dutch, English, Finnish, French, German, Greek, Hungarian, Italian, Japanese, Korean, Norwegian, Polish, Portuguese, Romanian, Russian, Simplified Chinese, Slovak, Slovenian, Spanish, Swedish, Turkish, Ukrainian.

The app follows the language of the phone; you can choose another one in the menu.

## What leaves the phone

| Where | What | When |
| --- | --- | --- |
| The AI provider you choose | text and photos of the meal with the location removed, its time, names of your own foods and recipes, your usual portions of the foods you mention, items of that meal you entered or removed; photos of a label you want read | only after you set up AI and give consent; with your own server the data goes only there |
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
- [Specification](docs/specification.md): what the app should do, the formulas and the data model.

## Data sources

- Basic foods: USDA FoodData Central, SR Legacy (public domain).
- Products: [Open Food Facts](https://world.openfoodfacts.org), Open Database License.
- Maps: [OpenFreeMap](https://openfreemap.org), © OpenMapTiles, data from OpenStreetMap.
- Terrain heights: Mapzen terrain tiles (EU-DEM, SRTM and others).
- Fonts: Bricolage Grotesque, Figtree and Playfair Display, SIL Open Font License.

## License

Copyright © 2026 Peter Bezemek · [roguebard.net](https://roguebard.net)

[GNU General Public License v3.0](LICENSE). You may use, change and share the app; if you distribute a changed version, you must publish its source code under the same license. The data and fonts above keep their own licenses.

## Music for the walk

The author also writes songs as Rogue Bard: blues, rock, jazz, ambient and orchestral. Six kilometres is about the length of a good playlist: [roguebard.net](https://roguebard.net).

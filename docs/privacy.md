# Befitting: privacy policy

Last updated: 29 December 2026

Befitting is a food and movement diary written by Peter Bezemek. It is published on Google Play by AEON GROUP and on the App Store and TestFlight by CENTAURY Plus s.r.o. Questions about privacy: [kontakt@aeon.sk](mailto:kontakt@aeon.sk).

## In short

- Your diary is stored on your phone. There is no Befitting server and no account, so we do not receive your data and cannot read it.
- There are no ads, no analytics and no crash reporting. Test versions on TestFlight are an exception, see [below](#test-versions-on-iphone).
- Some features talk to other services. Each is listed below with what it sends and how to turn it off.

## What the app stores on your phone

- **Food:** meals, their text and photos, your own foods and recipes.
- **Body:** weight, waist, height, year of birth, sex, goals, and the daily note with sleep and mood.
- **Movement:** recorded routes with location and time, steps, and energy calculated from them.
- **Health Connect data** on Android, if you turn it on.
- **Settings and keys.** AI keys and sign-ins are kept in the protected storage of the phone and are not part of the app's backups. On iPhone they cannot be moved to another phone through a phone backup either.

## Location

The app uses precise location to record the route, distance and climb of your walks and other activities. To record a walk by itself, it needs location **also when the app is closed or not in use**. Routes stay on your phone. Recording can be turned off in the menu under Activity tracking, and location can be withdrawn in the phone settings.

## Physical activity

Step and activity sensors are used to recognise that you started or stopped walking and to calculate energy. This data stays on your phone.

## Health Connect (Android only)

The iPhone version does not read or write Apple Health. On Android, if you turn Health Connect on, the app reads steps, weight, heart rate, resting heart rate and sleep, and only what you allow. It shows them in the diary and the statistics; weight is also used in the calculations. The app writes nothing to Health Connect and sends this data nowhere. It is never used for advertising, sold, or passed to an AI. You can turn reading off and delete the data in the app, under Health Connect in the menu.

## What leaves the phone

| Where | What | When |
| --- | --- | --- |
| The AI provider you choose: OpenAI (ChatGPT), Google, Anthropic, Groq, or your own server | text and photos of the meal with the location removed, its time, names of your own foods and recipes, your usual portions of the foods you mention, items of that meal you entered or removed; photos of a label you want read; your description of an activity you want estimated | only after you set up AI and agree to sending; you can withdraw consent in the menu under AI and key |
| Open Food Facts | the barcode | when you scan a product |
| Open Food Facts | product data and photos of the packaging, your account there, a random installation ID | only for products you choose to share; they become public |
| The speech service of your phone: Apple on iPhone, usually Google on Android | the recording of what you dictate, unless the phone transcribes it by itself | only while you dictate |
| OpenFreeMap (map) and Amazon Web Services (terrain heights) | numbers of map tiles, so an approximate area | when you view a map, and after a walk on a phone without a barometer; can be turned off |

As with any internet connection, these services also see your IP address. They handle the data under their own privacy policies. With free API keys, a provider may use what you send to improve its services.

Weight, routes, sleep, mood and notes are never sent to the AI.

## Backups and exports

A backup or an export is created only when you ask for it or turn on the weekly backup, and is saved where you choose. If you choose a cloud folder, its provider stores the file. Backups can be protected with a password.

On iPhone the diary, photos and routes are left out of iCloud and computer backups of the phone, so only a backup made in the app moves them to a new phone. Daily step counts and a few settings may be part of a phone backup.

Photos you take in the app are also saved to the photo library of the phone. If you back it up, for example with iCloud Photos or Google Photos, they are uploaded there like your other photos.

## Test versions on iPhone

If you install a test version through TestFlight, Apple collects crash logs and usage information and shares them with us, together with any feedback and screenshots you send. This cannot be turned off in TestFlight. Your diary is not part of it.

## Deleting your data

Deleted items stay in the trash for 30 days and then disappear. Data and backups in the menu can delete everything at once. Uninstalling the app also removes its data from the phone. On iPhone, the system may keep saved AI keys and sign-ins after that; delete everything in the app first to remove them. If you install the app again, it deletes them when it first starts. Copies you saved elsewhere, including meal photos in your photo library, products you shared with Open Food Facts and meals already processed by an AI provider have to be deleted there. An Open Food Facts account is deleted [on their website](https://blog.openfoodfacts.org/en/account-deletion), a ChatGPT account in ChatGPT.

## Children

The app is not intended for children.

## Changes

Changes to this policy are published on this page, with their history in the [repository](https://github.com/pietrobb/Befitting/commits/main/docs/privacy.md).

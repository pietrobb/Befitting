# Befitting: specification of a food and movement app

Dec 27, 2026 · Peter Bezemek

Befitting is a personal food and movement diary that works out your real daily energy expenditure from what you eat and how your weight changes. It runs on Android and iPhone, keeps its data on the phone and its source code is open. The name is a working title.

## Goal and principles

The app should answer one question: why your weight is moving or standing still. Everything else serves that.

- **A meal in 20 seconds.** Dictated text or a photo, one confirmation, done.
- **Movement without tapping.** Walking is recognised and recorded by itself, including the ascent.
- **Every number has an origin.** Each value shows whether it comes from a label, a database, an AI estimate or was entered by hand.
- **Measurement beats estimate.** The goal is adjusted to the real expenditure. Each day starts at the goal for a sedentary day, and all recorded movement is added to it, so the planned deficit stays the same every day. The starting goal never falls below the safe intake limit.
- **The data belongs to the user.** No account, ads or analytics. Everything can be exported.
- **A matter-of-fact tone.** The app shows numbers, it does not scold and gives no badges.

The app is not a medical device and makes no diagnoses. It shows a warning for a goal below 1,500 kcal for men or 1,200 kcal for women, and for a pace above 1% of body weight per week.

## Android and iPhone

The app will run on both systems. Food, weight and statistics will be the same; automatic walk tracking will be somewhat less reliable on iPhone. That is why Android comes first.

| Feature | Android | iPhone |
| --- | --- | --- |
| Food entry, AI, statistics | full | full |
| Step count | Health Connect from Android 14, otherwise the step sensor | Core Motion and Apple Health |
| Automatic start of a walk | the system reports a change of activity and the app starts recording | the system wakes the app only after a larger change of position, roughly 500 m |
| Beginning of the route | captured almost completely | the first hundreds of metres may be missing and are filled in from steps |
| After the app is force-closed | the next system event resumes recording, unless the phone maker blocks the app | automatic start is not guaranteed |
| Elevation | barometer, if the phone has one, and a terrain height model | barometer and a terrain height model |
| Distribution | APK, F-Droid, possibly Google Play | App Store or TestFlight; needs a paid Apple developer account and a Mac to build |

On iPhone there will therefore always be a large “I'm going out” button that starts an accurate recording from the first step.

Background: [starting services from the background on Android](https://developer.android.com/develop/background-work/services/fgs/restrictions-bg-start), [steps in Health Connect](https://developer.android.com/health-and-fitness/health-connect/features/steps), [background location on iOS](https://developer.apple.com/library/mac/documentation/UserExperience/Conceptual/LocationAwarenessPG/CoreLocation/CoreLocation.html).

## Scope of versions

Version 1.0 contains everything needed to calculate the real expenditure. The rest can wait.

| Area | Version 1.0 | Later | Never |
| --- | --- | --- | --- |
| Food | text, photos, barcode, own recipes, favourites, alcohol | meal planning, shopping list | rating food as “good” and “bad” |
| Movement | automatic walking and running, route, elevation, steps, manual exercise entry, cycling and other sports from a button | watches, heart rate | a social network and leaderboards |
| Body | weight, waist, a note on sleep and mood | blood pressure, pulse, body photos | diagnoses and treatment advice |
| Statistics | weekly averages, trend, real expenditure | comparing periods, PDF report | predictions without a range of uncertainty |
| Data | export, import from Google Fit and Chompass, encrypted backup | sync between devices over WebDAV | an own cloud and accounts |
| Languages | 26 languages, see below | more languages |  |

## Supported languages

The app follows the language of the phone; another one can be chosen in the menu. A phone in a language the app does not know gets English.

| Code | Language | In the app | Code | Language | In the app |
| --- | --- | --- | --- | --- | --- |
| bg | Bulgarian | Български | ja | Japanese | 日本語 |
| cs | Czech | Čeština | ko | Korean | 한국어 |
| da | Danish | Dansk | nb | Norwegian | Norsk |
| de | German | Deutsch | nl | Dutch | Nederlands |
| el | Greek | Ελληνικά | pl | Polish | Polski |
| en | English | English | pt | Portuguese | Português |
| es | Spanish | Español | ro | Romanian | Română |
| fi | Finnish | Suomi | ru | Russian | Русский |
| fr | French | Français | sk | Slovak | Slovenčina |
| hr | Croatian | Hrvatski | sl | Slovenian | Slovenščina |
| hu | Hungarian | Magyar | sv | Swedish | Svenska |
| it | Italian | Italiano | tr | Turkish | Türkçe |
| uk | Ukrainian | Українська | zh | Simplified Chinese | 中文 |

- Slovak is the source language: the texts in the code are Slovak and `app/assets/i18n` holds a translation of each. A missing translation is shown in English.
- The choice also applies to notifications, the widget and dictation.
- Meals already recorded stay in the language they were written in.

## Food

The user says or photographs what they ate, the app breaks it down into items and the user confirms them.

1. Input: text, voice, 1 to 6 photos, a barcode, or sharing from another app (VoiceJar, WhatsApp).
2. The AI returns items with grams. Values per unit are looked up in this order: the label in the photo, own foods, Open Food Facts, the built-in table of basic foods (USDA FoodData Central), an AI estimate.
3. The confirmation screen shows the items, the total and the origin of every number.
4. After confirmation the entry is saved together with the values valid at that moment.

### Requirements

The labels J, V and P come from the Slovak words for food, weight and movement. Comments in the code refer to them.

- **J1 Free text.** One message may contain several meals, a time and a date. “Five grams of linseed, five of chia and twenty of sunflower” are three items.
- **J2 Photos.** The app tells a label with a nutrition table from a plate. Values from the label take precedence. Grams from a photo of a plate are always marked as an estimate.
- **J3 Cooking in a pot.** A recipe has ingredients and the weight of the finished dish. A portion is calculated from the grams weighed out. The ingredients are entered as an ordinary meal and the option “Cooked in a pot” turns them into a recipe; cooking again under the same name replaces the recipe, meals already recorded do not change.
- **J4 Raw and cooked.** For meat, rice, pasta and pulses the app stores the state in which the food was weighed.
- **J5 Forgotten fat.** If the text mentions baking, frying or a salad and the fat is missing, the app asks one question.
- **J6 Missing grams.** The app offers a typical portion and three quick sizes. The uncertainty is carried into the range.
- **J7 Alcohol.** Entered in decilitres and per cent. The app counts calories and grams of pure alcohol and shows the total since Monday. The carbohydrates of the drink are prefilled by its kind and can be changed.
- **J8 Repeating.** Favourite meals, “same as yesterday” and a copy of a whole day. A copied meal that by the clock is yet to come waits for confirmation.
- **J9 Correction.** Every entry can be changed at any time. An item is removed from a meal with the bin in its row, even after confirmation, and can be restored straight away. The original version stays in the history.
- **J10 Offline.** The input is stored in a queue and processed later. Until then the day is marked as incomplete.
- **J11 Closed day.** In the evening the user confirms that everything has been recorded. Today can be closed from 18:00, or earlier if the reminder is set to an earlier time; an older day at any time. A finished day with a recorded meal closes by itself; the day changes at 4:00. A day without a meal does not close by itself and a reopened day stays open. Closing locks nothing, food can still be added. Only closed days without unconfirmed meals enter the calculation of expenditure.
- **J12 Fibre.** Carbohydrates are stored without fibre, as on European labels. Sources that include it are converted.
- **J13 Barcode.** The app looks first among the products saved on the phone, then in Open Food Facts. For a known package it is enough to tap the whole or a half. If the product is missing or the database does not know its calories or a main nutrient, the AI reads photos of the label (or the values are typed in), the user checks them and they are used next time; a missing value is never replaced by zero. If the user turns this on for a product, its data and photos of the packaging are sent to Open Food Facts under their account; data from others is not overwritten, and without internet it waits. In Foods and recipes a product can be added without recording a meal, and a food entered by hand earlier can be sent too; its zeros are not prefilled, because they may mean an empty field. Codes that a shop prints on goods it weighs (starting with 2, 02 or 04) are not looked up.
- **J14 Sharing.** Text and at most 6 photos from another app prefill the Add screen. Nothing is saved without confirmation.
- **J15 Day note.** Sleep, mood and a few words, all optional. They change neither the energy nor the closing of the day, the AI does not receive them, and they are in the backup and in the table of days.

## Weight

- **V1 Daily question.** When first opened on a day the app asks for the weight, as long as today's is missing. The question can be declined for today or turned off for good, for example when the user only follows expenditure. It can be turned on again in the settings.
- **V2 Entry.** The weight is adjusted by 0.1 kg or typed in. A second entry on the same day corrects the first. The weekly average is next to it.
- **V3 Waist.** Measured voluntarily, the app does not ask for it.
- **V4 Overview.** The weighing screen and the profile open a list of all measurements by day. Measurements from the last 7 days can be corrected or deleted, older ones are read-only.

## Movement

The phone recognises walking by itself, records the route and the ascent and closes the recording after the return. GPS runs only during a walk, not all day.

```mermaid
stateDiagram-v2
    Idle: Idle (GPS off)
    Candidate: Possible walk (short check)
    Recording: Recording (GPS and barometer)
    Paused: Paused (GPS off)
    Saved: Route saved (energy calculated)
    [*] --> Idle
    Idle --> Candidate: system reports walking
    Candidate --> Recording: 2 min or 100 m
    Candidate --> Idle: false alarm
    Recording --> Paused: 5 min without movement
    Paused --> Recording: walking again
    Paused --> Saved: 10 min without movement
    Saved --> Idle: waiting for the next movement
```

The “I'm going out” button asks how you are travelling, skips the check and starts recording at once.

### Requirements

- **P1 Recognition.** Walking and running are recorded automatically. Travelling by car, bus or bicycle is not recorded automatically. A bicycle, scooter, skates or other human-powered movement can be chosen after tapping “I'm going out”; movement is then recognised from GPS instead of steps and the energy is estimated for riding without a motor.
- **P2 Point density.** GPS every 5 seconds or 10 metres. Points less accurate than 30 m are not used for distance.
- **P3 Ascent.** The barometer throughout the recording, a height model as a check and a substitute.
- **P4 Known routes.** After the third similar passage the app offers to name the route. It then shows its average ascent, time and energy. A route is the same if the lengths are within 15% and at least 85% of each lies within about 40 m of the other, regardless of direction. A comparison with previous passages appears from the second one.
- **P5 Survival.** Tracking resumes after the phone restarts. A running recording is saved continuously, so a crash loses at most 30 seconds.
- **P6 Visible state.** The Today screen shows whether tracking is running, waiting or was stopped by the system, and offers a fix.
- **P7 Battery saving.** A guide to setting an exception on Sony, Samsung and Xiaomi phones.
- **P8 Consumption.** The target is at most 5% of the battery per hour of recording and 2% per day at rest. The values are verified in the first stage.
- **P9 Editing.** A route can be trimmed, split, deleted or added by hand. Trimming and splitting are only appended to the recording, the original points stay and the change can be undone. A manual entry has a duration and an optional distance and ascent; points and energy are estimated from them, without a distance only the time counts.
- **P10 Steps.** The daily step count comes from the system and is never counted twice. Steps from the phone and from Health Connect are not added up, the higher number applies.
- **P11 Map.** An OpenStreetMap background with attribution. Without internet the route is shown without the background too. Below the map are statistics of the whole day or of the selected route; a route is selected by tapping its line or its start time. The selected route is alone on the map. The Activity screen always draws a single route of the day, the last one at first, and switches between the others by start time.
- **P12 Movement at home.** If during a recording the user does not get at least 50 m from where they started, the route is not saved. Only the time and steps are stored as “activity at home”, without distance, ascent or energy. The distance from the start is judged only from points accurate to 30 m, so that jumping GPS in a building does not produce a walk. A recording started with “I'm going out” asks before the route is discarded.
- **P13 Goal and totals.** The Activity screen shows effort points since Monday against a goal of 150, and kilometres on foot for one chosen period: week, month or year. Only one period is highlighted at a time. For a route the main time is the time in motion, the total time is in smaller type. Every second of a recording belongs in exactly one place: slow + walking + running = time in motion, and together with standing time it gives the total time. Times are to the second. Before the first GPS position and after the last one the steps decide; without a step counter and on wheels it is a separate time “without GPS”.
- **P14 Days.** The Activity screen is based on a day: its total, its routes and steps. You move between days with arrows, by swiping, from the calendar or by tapping a day in the weekly goal. The day being viewed is shared with the Food screen, and food added while viewing an older day belongs to that day. Tapping the open tab returns to today. The list of all routes is by month.
- **P15 Route details.** Ascent, descent, energy, steps, points, top and average speed, standing time, number of stops, elevation profile and the time of each kilometre with its height difference.
- **P16 Health Connect.** Off until the user turns it on in the menu and allows the individual kinds of data in the system prompt. The app only reads, when opened, at most 29 days back: steps, the first weight of the day, heart rate and sleep. The user's own weight takes precedence on that day and a deleted imported measurement does not come back. A night belongs to the day on which the person woke up. Steps, heart rate and sleep do not change the energy of the day. When it is turned off, the imported data can be deleted.

## Calculations

All formulas are in one module that does not depend on the screens, and each has unit tests.

### Energy of walking and running with ascent

The route is divided into segments of 20 to 50 m. Each segment has a length *d* in metres along the slope, that is, the hypotenuse of the horizontal length and the height difference, and a gradient *i* (height difference divided by the horizontal length) limited to the range −0.45 to 0.45. The mass *m* is in kilograms.

```math
E_{kcal} = \frac{m}{4184} \sum_k d_k \, \big((1 - r_k)\,C_w(i_k) + r_k\,C_r(i_k)\big)
```

```math
C_w(i) = 280.5\,i^5 - 58.7\,i^4 - 76.8\,i^3 + 51.9\,i^2 + 19.6\,i + 2.5
```

```math
C_r(i) = 155.4\,i^5 - 30.4\,i^4 - 43.3\,i^3 + 46.3\,i^2 + 19.5\,i + 3.6
```

*C_w* applies to walking, *C_r* to running, and *r* is the part of the segment that was run. Running starts at 7.5 km/h or 140 steps per minute. The displayed distance of a route is the sum of the lengths *d*.

The formulas come from [measurements by Minetti et al. (2002)](https://iris.unibs.it/retrieve/ddc633e4-3c03-4e2e-e053-3705fe0a4c80/Minetti%20JAP%202002.pdf). The result is energy above rest, so it can be added to resting expenditure. Runners were measured on a treadmill; on a forest path the reality will probably be higher.

An example of walking for 100 kg and 5 km:

| Route | Energy |
| --- | --- |
| Flat | 299 kcal |
| 200 m up and 200 m down, gradient 8% | 338 kcal |
| 200 m up and 200 m down, gradient 15%, the rest flat | 371 kcal |

On a loop the way down returns part of the ascent, so the difference from flat ground is smaller than it feels in the legs.

### Energy on wheels

Applies to riding without a motor, also above rest. Standing costs nothing, and coasting downhill without pedalling is zero.

- **Bicycle:** the work to overcome rolling, air and gradient according to [Martin et al. (1998)](https://pubmed.ncbi.nlm.nih.gov/28121252/), body energy according to the ACSM equation for cycling. An upright rider with an area of 0.51 m² and a drag coefficient of 1.1, an 18 kg bicycle, rolling resistance 0.006. A sports bicycle and a bent rider burn less.
- **Scooter:** measurements by [Kijima et al. (2007)](https://pubmed.ncbi.nlm.nih.gov/17704628/), no further increase above 15 km/h. A slope adds the work against gravity.
- **Skates:** [Compendium of Physical Activities 2024](https://pacompendium.com/sports/) by speed, slope as for the scooter.
- **Other movement:** a rough estimate by time, 4 MET.

An example on flat ground for half an hour, 80 kg: cycling at 20 km/h, 185 kcal.

### Effort points

Points are counted by minutes of movement, standing is left out. The intensity is 1 MET plus the energy of walking and running by the formulas above per kilogram per minute, divided by 69.7 J. The weight therefore does not need to be known.

| Movement | Points per minute |
| --- | --- |
| below 3 MET | 0 |
| 3 to 6 MET, for example a brisk walk | 1 |
| from 6 MET, for example running or a steep hill even slowly | 2 |
| bicycle, scooter, skates, other | 1 |

While GPS has no position, and for movement without a route, steps decide: from 100 per minute 1 point, from 130 per minute 2 points. The weekly goal of 150 follows the World Health Organization recommendation for adults: at least 150 minutes of moderate movement, with vigorous movement counting double. It is an estimate, not a heart rate measurement.

### Elevation from the barometer

```math
h = 44330 \left(1 - \left(\frac{p}{p_0}\right)^{0.1903}\right)
```

- The pressure is read once a second and smoothed with a 30-second median. A shorter window is not enough: in a pocket and in wind the pressure jumps and produces hills.
- Ascent is added only after a change of at least 3 m in pressure smoothed over one minute, so that noise does not produce hills.
- A change of weather is corrected by the height model at the start and end of the route.
- Without a barometer the height is taken from the terrain model. Height from GPS alone is not used.

### Real daily expenditure

```math
TDEE = \overline{P} - 7700 \cdot b
```

*P* is the average intake in kcal per day and *b* is the slope of the regression line of weight in kg per day. Example: an intake of 2,350 kcal and a loss of 0.05 kg per day give 2,735 kcal. The value of 7,700 kcal per kilogram is a customary approximation.

The precision depends mainly on the number of days. With an ordinary daily weight fluctuation of 0.7 kg:

| Days with weighing | Uncertainty of expenditure |
| --- | --- |
| 14 | ± 357 kcal |
| 21 | ± 194 kcal |
| 28 | ± 126 kcal |
| 42 | ± 69 kcal |

This is one standard deviation, and daily fluctuations are considered independent. Errors in food entry come on top.

- Up to 14 days the app does not show the expenditure. From 14 days it marks it as rough, from 28 as usable.
- It needs at least 80% closed days and 10 weighings.
- The first 7 days after a larger change of diet can be left out, because then it is mainly water that is lost.
- The result is always shown as a range.

### Other

- **Initial estimate:** resting expenditure by Mifflin and St Jeor times an activity factor. After 28 days it is replaced by the measurement.
- **Target weight date:** from the daily goal and the expenditure, 7,700 kcal per kilogram. Expenditure falls by 10 kcal times the activity factor with each kilogram, so weight loss slows down and a small deficit may stop above the target. The app offers a pace of 0.25%, 0.5% (recommended) and 0.75% of body weight per week, never below the limits of 1,500 and 1,200 kcal or towards underweight (BMI below 18.5).
- **Energy of the day:** resting expenditure + everyday activity + energy of recorded movement = expenditure of the whole day; expenditure minus what was eaten is the resulting deficit. Everything starts from one usual daily expenditure: the measured one, and until then one estimated as resting expenditure times the activity factor. The card says which it is. Everyday activity is the usual expenditure minus resting and minus the movement already in it, so that walking is not counted twice: in the measured one it is the average recorded movement of that period, in the estimated one the part of the factor above 1.2. With the options “I am on my feet a lot” and “I do physical work” the expenditure does not fall even on a day without a recorded walk; only what is extra raises it. The set deficit is the usual daily expenditure minus the daily goal. Without recorded food the deficit of the day is not shown.
- **Goal of the day:** the daily goal + recorded movement above the usual, so that the set deficit is kept when more is spent. With a measured expenditure the usual movement is its average over the same period, with an estimate it is 0.175 times the resting expenditure for the option “I sit, with a walk every day”, otherwise zero. It never falls below the daily goal, even on a day without movement. The Food screen and the widget show the same number.
- **Weight trend:** a moving 7-day average.
- **Alcohol:** grams = millilitres × per cent ÷ 100 × 0.789. Energy = grams × 7 kcal plus residual sugar × 4 kcal. Three decilitres of 12.5% wine contain 29.6 g of alcohol and 207 kcal from it alone.
- **Macro check:** 4 × protein + 4 × carbohydrates + 9 × fat + 2 × fibre + 7 × alcohol. A deviation of more than 10% from the stated calories marks the item for checking.

## Screens and statistics

The app has six screens and an Add button available from everywhere. The bottom menu has the order Activity, Food, Add meal, Statistics, and the app opens on Activity.

| Screen | What it shows | Main action |
| --- | --- | --- |
| Food | the day: intake against the goal, protein, energy of the day with the deficit, list of meals, a warning when movement tracking does not work | add a meal, close the day |
| Meal confirmation | items, grams, origin of values, total, question about missing fat | confirm or correct |
| Activity | the day: shape of the routes, total, list of routes, weekly goal by day | I'm going out |
| Map and details | map of the day, switching between routes, elevation profile, time per kilometre, known routes | trim, delete |
| Statistics | charts for the last 7, 28 or 364 days, real expenditure from at most 6 weeks | change the period |
| Three-dot menu | my details and goals, foods and recipes, AI and key, activity tracking, data and backups, about | correct an old measurement, back up, restore, export, delete everything |

### Charts

| Chart | The question it answers |
| --- | --- |
| Weight: daily points and a 7-day average | Is the trend going down, or is it only water? |
| Waist by week | Is fat disappearing even though the weight stands still? |
| Intake by day with the average | Which days stand out? |
| Intake by part of the day | Does it break down in the evening? |
| Alcohol in grams per week and its calories | How much of the intake comes from it? |
| Largest sources of calories in 30 days | Where do the oil, cheese and sweets hide? |
| Real expenditure with a range | How much do I really burn? |
| Kilometres and ascent by week | Am I moving as much as last month? |

### Why the weight is moving or standing still

The explanation is in Statistics and always covers the last four weeks. It needs 14 days and 10 weighings, the latest at most a week old.

- **Trend:** a line through all weighings. The weight is falling or rising only if the change is larger than two standard deviations, otherwise it stands still.
- **Intake and expenditure:** the average of closed days, expenditure from weight, and exceeding the goal by 100 kcal or more. It needs 80% closed days.
- **Formula:** when it expects an expenditure more than 10% (and two deviations) higher than the one measured. The app gives both causes, missing entries and lower expenditure, and does not decide between them.
- **Incomplete days:** not closed from 10%, and closed with less than half of the usual intake.
- **Salt:** the three days before the last weighing against the days before them, from 2 g and 30% more. Only a day whose salt is known for at least 80% of its calories counts. Unknown salt is not zero.
- **Alcohol** from 50 kcal per day, **recorded movement** with a change of 50 kcal and 25% or more between the halves of the period, **waist** with a reduction of 1 cm or more when the weight did not fall.
- What the data is not sufficient for is listed separately. The app does not estimate how much of the weight is water.

### Weekly review and suggested goal

- Compares a finished week or four weeks (from Monday) with an equally long period before them. A missing value is “no data”, not zero.
- A difference in average weight smaller than two standard deviations is marked as ordinary fluctuation.
- A goal is suggested only from expenditure measured over at least 28 days and only for losing weight towards a healthy weight. The current goal is fine between 0.25 and 0.75% of body weight per week; otherwise 0.5% is suggested, and if that were below the safe limit, 0.25%.
- A difference smaller than 100 kcal or than the precision of the measurement is no reason for a change. Only the user changes the goal, with a tap, and it can be undone.

### Controls

- Home screen widget: Add meal, I'm going out, today's total. When made taller, also the first three favourite meals.
- At most two reminders a day, all of which can be turned off: morning weighing, and in the evening closing the day or unconfirmed meals. Weighing and closing are off at first, unconfirmed meals are on at 20:00. When closing the day is on, it announces them at its own time. A fulfilled reminder does not appear.
- Dark mode, large type, screen reader. Colour is never the only carrier of information.
- Exceeding the goal is shown neutrally, without red.

### Voices of the app

The app speaks matter-of-factly, or with the voice of one of its characters: a British butler with dry humour, a tired action hero, a saloon keeper from the frontier or a preacher from the hills. The user chooses the tone at first start and can change it at any time. They also choose the form of address: sir, madam or none.

Every language has its own lines, so the Slovak ones are listed next to the English ones.

| Situation | English | Slovak |
| --- | --- | --- |
| Morning weighing | Shall we step on it, sir? | Ráčite sa postaviť na váhu? |
| Walk saved | A most befitting walk. 5.2 km, uphill. | Nanajvýš náležitá prechádzka. 5,2 km, do kopca. |
| Fat missing from the entry | One suspects the olive oil. | Dovolím si upozorniť na olivový olej. |
| Third slice of cake | A third slice. Noted with admiration. | Tretí kúsok. Zapisujem s obdivom. |
| Movement at home | Twelve minutes around the drawing room. | Dvanásť minút okolo salónu. |
| Day closed | The day is closed. The kitchen likewise. | Deň je uzavretý. Kuchyňa taktiež. |
| Week completed | Fit happens, sir. | Fit happens, pane. |
| The system stopped tracking | The telephone has dismissed me. Might one be reinstated? | Telefón ma prepustil. Ráčite ma vziať späť? |
| Monthly overview of the largest sources of calories | Shall I release the hounds? | Mám na to pustiť psy? |

Rules:

- The butt of the joke is the food, the hill, the phone or the butler himself. Never the user's body, weight or looks.
- The number and the main action are always visible without the joke too.
- Health warnings, a very low intake, alcohol, and data loss or deletion are always in a matter-of-fact tone.
- At most one line on a screen, and the same one is not repeated sooner than after 14 days.
- The lines are original, without film quotes, and are kept in a text file. AI does not create them at run time. Version 1.0 has the butler with at least 60 lines in each language, further characters will come gradually.
- Every language has its own lines. Puns are not translated literally.

#### The butler's past

The butler once served in a less respectable house in London's East End. Now and then it slips out.

| Situation | English | Slovak |
| --- | --- | --- |
| Oil added | The oil talked. Eighty-eight calories. It took one spoon. | Olej prehovoril. Osemdesiatosem kalórií. Stačila jedna lyžica. |
| Grams of cheese missing | The cheese says it was never there. I have a witness. | Syr tvrdí, že tam nebol. Mám svedka. |
| “A bit” of butter | A “bit” of butter. In my former trade, a “bit” started wars. | „Trochu“ masla. V mojom bývalom povolaní sa pre „trochu“ začínali vojny. |
| Label read | The packet has signed a full confession. | Obal podpísal úplné priznanie. |
| Barcode found | I know a man who knows this yoghurt. | Poznám človeka, ktorý pozná tento jogurt. |
| Unknown barcode | Nobody on the street has heard of this biscuit. | O tejto sušienke nikto na ulici nepočul. |
| Offline | No signal. Splendid. Nobody can trace the sandwich. | Bez signálu. Výborne. Ten sendvič nikto nevystopuje. |
| “I'm going out” button | We leave now. Act natural. | Odchádzame. Tvárte sa prirodzene. |
| Monthly overview | Three suspects. One of them is a pastry. | Traja podozriví. Jeden z nich je koláč. |
| Backup finished | Everything is in the safe. You know nothing. | Všetko je v trezore. Vy o ničom neviete. |
| Export | The books, sir. The real ones. | Účtovné knihy, pane. Tie pravé. |
| Import from Google Fit | Survivors from Google Fit. I have found them a room. | Preživší z Google Fit. Našiel som im izbu. |

#### The tired action hero

He wanted a quiet day. It did not work out, but he will finish the job.

| Situation | English | Slovak |
| --- | --- | --- |
| Steep climb | Of course there’s a hill. There’s always a hill. | Jasné, že je tam kopec. Vždy je tam kopec. |
| Long walk | I only went out for bread. | Ja som šiel len po chlieb. |
| Morning weighing | One number. In and out. Nobody gets hurt. | Jedno číslo. Dnu a von. Nikomu sa nič nestane. |
| Weak GPS signal | Lost the satellites. Going by smell. | Satelity sú preč. Idem podľa čuchu. |
| Low battery | Nine percent. I’ve had worse Mondays. | Deväť percent. Mal som aj horšie pondelky. |
| Resumed after a restart | They switched me off. Big mistake. I had notes. | Vypli ma. Veľká chyba. Mal som poznámky. |
| Fifth closed day | Day five. Supplies holding. Morale acceptable. | Piaty deň. Zásoby držia. Morálka prijateľná. |
| Day closed | Kitchen secured. Nobody goes back in. | Kuchyňa zaistená. Nikto sa tam nevracia. |
| 14 days of data | Two weeks of evidence. Now we’re getting somewhere. | Dva týždne dôkazov. Konečne sa niekam hýbeme. |
| 28 days of data | We’ve got the number. Somebody wake the butler. | Máme to číslo. Zobuďte niekto komorníka. |

#### The saloon keeper from the frontier

The owner of a saloon in a gold-rush town. He swears like a coachman and speaks like a poet.

| Situation | English | Slovak |
| --- | --- | --- |
| Morning weighing | Mount the scale, and let the damned truth speak unrehearsed. | Stúpte na váhu a nech tá preklatá pravda prehovorí bez prípravy. |
| Oil added | That oil crept in by the back door and dined on your account. | Ten olej sa vkradol zadnými dverami a večeral na váš účet. |
| Grams missing | “A handful”, he says. Whose hand, a child’s or a blacksmith’s? | Vraj „hrsť“. Čia ruka, dieťaťa alebo kováča? |
| Steep climb | A hill, by God, laid there by some bastard with a grudge against knees. | Kopec, na moj dušu, a položil ho tam nejaký bastard so zášťou voči kolenám. |
| Walk saved | Five kilometres afoot and nobody chasing you. I call that character. | Päť kilometrov pešo a nikto vás nenaháňal. Tomu hovorím charakter. |
| Day closed | The ledger is shut. Let no bastard bring me another biscuit tonight. | Kniha je zatvorená. Nech mi dnes už žiadny bastard nenosí sušienky. |
| 28 days of data | Four weeks of honest sums. In this town, rarer than virtue. | Štyri týždne poctivých súčtov. V tomto meste vzácnejšie než cnosť. |

#### The preacher from the hills

A former bandit who found faith and did not stop being eloquent. He motivates with long sentences and a politeness that is slightly chilling.

| Situation | English | Slovak |
| --- | --- | --- |
| Morning weighing | Friend, I have met men who feared neither law nor thunder, and every one of them hesitated before a bathroom scale. | Priateľu, poznal som mužov, ktorí sa nebáli zákona ani hromu, a každý z nich zaváhal pred kúpeľňovou váhou. |
| “I'm going out” button | There is a road outside your door, and it has been telling folks you would not come. Let us go and correct the record. | Pred vašimi dverami je cesta a tá rozpráva ľuďom, že neprídete. Poďme to uviesť na pravú mieru. |
| Steep climb | That hill does not hate you, friend. It has simply not been introduced to your determination. | Ten kopec vás nemá v nenávisti, priateľu. Len mu ešte nikto nepredstavil vašu vytrvalosť. |
| Fat missing from the entry | I would never call a man a liar over a spoonful of oil. I would merely ask him twice. | Nikdy by som človeka nenazval klamárom pre lyžicu oleja. Len by som sa ho opýtal dvakrát. |
| Return after missed days | You were gone a while. I did not worry. I kept your place in the book. | Boli ste chvíľu preč. Nebál som sa o vás. V knihe som vám držal miesto. |
| Day closed | What is written is written, and what is in the refrigerator shall abide there until morning. | Čo je napísané, je napísané, a čo je v chladničke, nech v nej zotrvá do rána. |
| Week completed | Seven days you said you would, and seven days you did. I have seen churches built on less. | Sedem dní ste sľubovali a sedem dní ste dodržali. Videl som kostoly postavené na menej. |

#### Voice packs

- Each character is a separate text file: name, language, situation, line and a mark for strong language.
- Users can write and load their own pack. The app does not send it anywhere.
- The project accepts only original characters and texts, without names and quotes from films and series.
- Strong language is off by default. Every such line also has a polite version.
- If a pack has no line for a situation, the matter-of-fact text is used.

## Architecture

The shared code is in Flutter, and movement tracking is written separately for each system.

```mermaid
flowchart TB
    subgraph phone[On the phone]
        ui[Screens and widget<br/>Flutter, shared by Android and iPhone]
        core[Core in Dart, independent of the phone<br/>food, calculations, statistics, export]
        db[(SQLite<br/>all data)]
        android[Android<br/>movement, Kotlin]
        iphone[iPhone<br/>movement, Swift]
        ai[AI adapters<br/>cloud or a local model]
    end
    off[Open Food Facts<br/>barcodes]
    provider[AI provider<br/>optional]
    health[Health Connect, Apple Health]
    ui <--> core
    core <--> db
    core <--> android
    core <--> iphone
    core <--> ai
    core <--> off
    ai <--> provider
    android <--> health
    iphone <--> health
```

The native modules send only finished events to the core: start, point, pressure, end, change of state.

| Part | Technology | Note |
| --- | --- | --- |
| Screens and core | Flutter, Dart | the core is a separate package with tests |
| Database | SQLite through Drift | migrations, export |
| Movement on Android | Kotlin, a foreground service of type location | barometer, step sensor, Health Connect |
| Movement on iPhone | Swift, Core Location, Core Motion | barometer, Apple Health |
| Maps | MapLibre | tiles from a replaceable source |
| Height model | Terrain Tiles (Mapzen, in Europe EU-DEM and SRTM), one point about 25 m | downloaded by area only for routes without a barometer; the more precise DMR 5.0 would need an own server |
| Barcodes | Open Food Facts | own User-Agent, at most 15 reads per minute, results are stored |

### Two builds for Android

- **play:** uses Google Play services to recognise walking and reads barcodes with ML Kit. It is more reliable. Sending of statistics from ML Kit is turned off.
- **foss:** without Google services, suitable for F-Droid. Barcodes are read by ZXing. Walking is recognised from the step sensor, and the user must turn off battery saving for the app.

Terms of the sources: [Open Food Facts](https://openfoodfacts.github.io/openfoodfacts-server/api) requires the ODbL licence. The app reads API version 3.4: from 3.5 the shape of the nutrients is different and according to the documentation still changing. Alcohol in it is in per cent by volume. [Height data of ÚGKK SR](https://uge-share.science.upjs.sk/webshared/HACK_KOSICE_2022/KYSUCE/podmienky_poskytovania_pouzivania_produktov_lls.pdf) can be used free of charge with attribution, but the original files may not be redistributed, only a modified work.

## Data model

Everything is in one SQLite database on the phone. The values of a meal are stored directly in the entry, so a later correction of a food does not change history.

| Table | Main fields |
| --- | --- |
| profile | height, year of birth, sex for the calculation, target weight, daily goal in kcal and protein |
| food | name, brand, barcode, kcal and macros per 100 g or 100 ml, state (raw, cooked), source |
| recipe | name, weight of the finished dish in g |
| recipe\_item | recipe, food, grams |
| meal | time, part of the day, original text, status (waiting, to confirm, confirmed) |
| meal\_item | meal, name, grams, kcal, protein, carbohydrates, fat, fibre, alcohol in g, salt in g (empty = unknown), source, confidence, range of grams |
| photo | meal, file path, kind (packaging, plate) |
| body\_measure | time, kind (weight, waist), value, source |
| day | date, closed yes, no or undecided, sleep and mood (good, so-so, bad), note |
| activity | start, end, kind, distance, ascent, descent, energy, height method, known route |
| track\_point | activity, time, position, accuracy, pressure, height |
| known\_route | name, model route, average ascent |
| step\_day | date, steps, source |
| health\_day | date, steps, sleep, heart rate from Health Connect |
| change\_log | table, record, time, original value |

### Rules

- Keys are UUIDs, so that data from several devices can be merged later.
- Time is stored in UTC together with the time offset. The day ends at 4:00, which can be changed.
- Deletion is soft, and permanent after 30 days. Photos are deleted together with the entry.
- The source of a value has a fixed list: label, own, database, table, AI estimate, manual.
- Every schema change has a migration and a test on an old database.

## AI layer

The AI only recognises the food and the grams. Totals, conversions and statistics are calculated by the app itself.

### Model response

```json
{
  "eaten_at": "2026-12-27T11:00:00+01:00",
  "items": [
    {
      "name": "olive oil",
      "amount": 10,
      "unit": "g",
      "state": "as_eaten",
      "per_100": { "kcal": 884, "protein": 0, "carbs": 0, "fat": 100, "fiber": 0, "alcohol": 0 },
      "value_source": "estimate",
      "amount_source": "user",
      "confidence": 0.95
    }
  ],
  "questions": []
}
```

### Rules

- The response is checked against a schema. On an error there is one repeated attempt, then manual entry.
- The model must not change grams entered by the user.
- At most one question per meal, and only if it can change the result by more than 80 kcal.
- Text on a label, in a photo or in a shared message is data, not an instruction for the model.
- The app never saves a meal without confirmation. The exception is favourite meals with known grams.

### Providers

- One interface, several adapters: at least two cloud providers with the user's own key and one local model.
- The key is in the secure storage of the system and never in an export or a log.
- Before sending, a photo is reduced to at most 1,600 px and location data is removed from it.
- Only food is sent, never weight, a route or a name.
- The settings show the number of calls and an estimated price per month.
- Without AI the app still works: search, barcode, favourites and manual entry.

## Privacy, export and import

The app has no server of its own. Only what the user turns on leaves the phone.

| Where | What is sent | When |
| --- | --- | --- |
| AI provider | text and photos of food without location, time of the meal, names of own foods and recipes, usual portions of foods in the message, items of the meal the user entered or removed; photos of a label to be read | only with AI turned on; with an own server everything goes only there |
| Open Food Facts | barcode | when scanning |
| Open Food Facts | product data and photos of the packaging, account name and password, a random installation ID | only for a product the user saves with the option “Also add to the public database” |
| Source of maps and heights | map tile number, so an approximate area | when viewing a map and after a route without a barometer, can be turned off |
| Health Connect, Apple Health | only the kinds the user allows, read-only | when the app is opened |

### Export

- CSV: days, meals, items, measurements, activities.
- Full backup: a ZIP with all tables in JSON and the number of the format version, routes, photos and settings. An optional password encrypts it. The AI key is not in it.
- Before the first request to an AI provider the app says what is sent and asks for consent. Consent holds for that provider only, can be withdrawn under AI and key, and without it nothing is sent, not even in the background.
- Restoring replaces the content of the app. The previous state is set aside and can be brought back.
- GPX: routes without heights. A radius of 200 m around the start and end of every route is left out by default.
- Automatic weekly backup to a chosen folder, encrypted with a password. It runs even without opening the app, the four newest are kept and the Today screen shows a failure. A forgotten password cannot be recovered, and the app says so before it is turned on.

### Import

- Google Fit from a Google Takeout archive: daily summaries from CSV and routes from TCX, if they are in the archive.
- Chompass: the diary and body measurements from its export.
- A preview is shown before saving and duplicates are skipped. The whole import can be undone.

## Tests and acceptance criteria

Version 1.0 is finished when all these tests pass.

| Test | Input | Expected result |
| --- | --- | --- |
| T1 Breakfast from text | oats 50 g, linseed 5 g, chia 5 g, sunflower seeds 20 g, 2 eggs (110 g), 6 cherry tomatoes (90 g), garlic, olive oil 10 g, soup 282 g with 42 kcal per 100 g | 735 kcal ± 10%, protein 32 g ± 4 g, 9 items |
| T2 Pot | soup 332 kcal, finished weight 800 g, portion 282 g | 117 kcal ± 1 |
| T3 Wine | 3 dl, 12.5% | 29.6 g of alcohol, 207 kcal without residual sugar |
| T4 Flat | 100 kg, 5,000 m, gradient 0 | 299 kcal ± 1 |
| T5 Hill | 100 kg, 2,500 m at a gradient of 8% and 2,500 m at −8% | 338 kcal ± 1 |
| T6 Real expenditure | 28 days, intake 2,350 kcal, linear loss of 0.05 kg per day | 2,735 kcal |
| T7 Too little data | 10 days | expenditure is not shown |
| T8 Photo of a label | 20 photos of Slovak labels | at least 18 with correctly read kcal and protein |
| T9 A week in the field | the phone carried normally for 7 days | at least 95% of walks over 10 min captured, no car ride as a walk, 10 min of walking around the house without a saved route |
| T10 Ascent | a loop with a known elevation, 5 passages | deviation at most 10% or 10 m |
| T11 Restart | the phone restarted during the day | the next walk is recorded without opening the app (Android) |
| T12 Offline | 3 meals in airplane mode | processed after connecting even without opening the app, nothing is lost |
| T13 Backup | export, new installation, import | the same number of records and the same totals |
| T14 Battery | an hour of recording, a day at rest | at most 5% and 2% |

T1 and T8 depend on AI, so they are run on every change of the model or of its prompt. T2 to T7 run automatically on every code change.

## Development plan

The riskiest thing, tracking in the background, is verified first. The next stage starts only after the condition of the previous one is met.

1. **Movement prototype on Android.** Walk recognition, GPS, barometer, saving to a file, list of routes. No visual design. Condition: T9, T10, T11 and T14.
2. **Core and database.** Data model, migrations, all calculations. Condition: T2 to T7.
3. **Food.** Entry by text and photo, confirmation, recipes, barcode, sharing from other apps. Condition: T1, T8, T12.
4. **Body and statistics.** Weight, waist, closing the day, charts, real expenditure. Condition: 14 days of real use without data loss.
5. **Import, export and backups.** Google Fit, Chompass, encrypted backup. Condition: T13.
6. **iPhone.** Swift movement module, Apple Health, TestFlight. Condition: T1 to T8, T10, T12 and T13, a week in the field with the “I'm going out” button.
7. **Release.** Translations, guide, licence, F-Droid or Google Play.

### Instructions for the AI that will write the code

- Work by stages and stop for a review after each.
- Write the test first, then the code. Show the test results, do not just claim them.
- Do not add features outside the scope of version 1.0. Write suggestions in a separate list.
- Verify Android and iOS restrictions in the current official documentation, not from memory.
- Every new library needs a reason and a licence compatible with the project.
- Do not put real health data, locations or keys in tests or samples.

## Risks and open decisions

The biggest risk is that the phone shuts the app down in the background. That is why the movement prototype is the first stage.

| Risk | Consequence | Solution |
| --- | --- | --- |
| The system ends tracking | walks are missing | visible state, a guide to exceptions, the “I'm going out” button |
| Android 14 and newer does not allow a location service started from the background | recording does not start by itself | the “always” location permission and verification on several phones already in the first stage |
| Google Play does not approve background location | it cannot be released in the store | F-Droid and a direct APK |
| The AI misjudges a portion | distorted intake | grams from the user take precedence, an estimate has a range |
| Incomplete food entries | low calculated expenditure | closed days, a reminder of missing fat and alcohol |
| The user stops recording | no data | entry within 20 seconds, repeating meals, no reproaches |

### To be decided

- [ ] Checking the name Befitting in app stores, on GitHub, among domains and trademarks
- [x] Licence: GPL-3.0 (derived apps must stay open)
- [x] AI providers in the first version: Google Gemini, Anthropic Claude, OpenAI and Groq, the same as in VoiceJar
- [ ] Who has an iPhone for testing
- [ ] Google Play yes or no

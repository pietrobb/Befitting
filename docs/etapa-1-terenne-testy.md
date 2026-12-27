# Etapa 1: terénne testy prototypu pohybu

Prototyp zaznamenáva chôdzu sám na pozadí. Emulátor overil logiku, tieto štyri testy musia prebehnúť na skutočnom telefóne. Bez nich etapa 1 nie je splnená.

## Inštalácia

1. Skopírujte do telefónu `dist/befitting-play.apk` a nainštalujte ju. Je to hlavná zostava.
2. Otvorte appku a pri každom upozornení ťuknite na **Opraviť**, kým nezmiznú. Poloha musí byť **Povoliť vždy** a **presná**.
3. Zapnite **Zaznamenávať chôdzu automaticky**. V lište zostane stále upozornenie „Čakám na chôdzu“, bez neho by systém appku uspal.

`dist/befitting-foss.apk` funguje bez služieb Googlu a dá sa nainštalovať vedľa prvej. Batériu merajte vždy len s jednou zapnutou.

Appku nezatvárajte cez „Vynútiť zastavenie“. Android ju potom nesmie zobudiť, kým ju znova neotvoríte.

## T9: týždeň v teréne

Noste telefón 7 dní ako obvykle a zapisujte si:

| Dátum | Od – do | Čo to bolo (prechádzka, auto, bicykel, doma) | Čo zapísala appka |
| --- | --- | --- | --- |

Splnené, ak:

- je zachytených aspoň 95 % prechádzok dlhších ako 10 minút,
- žiadna jazda autom nie je zapísaná ako chôdza,
- 10 minút chodenia po dome je zapísaných ako „Pohyb doma“, bez trasy.

## T10: stúpanie

Prejdite päťkrát rovnaký okruh so známym prevýšením a skončite tam, kde ste začali. Najlepšie je mať na ňom aspoň 100 m stúpania.

Splnené, ak sa stúpanie líši od skutočného najviac o 10 % alebo o 10 m. Bez barometra v telefóne sa test nedá urobiť, appka na to upozorní.

## T11: reštart

Počas dňa reštartujte telefón, odomknite ho a appku neotvárajte. Choďte sa prejsť aspoň na 10 minút.

Splnené, ak je prechádzka v zozname. Pred prvým odomknutím po reštarte Android appku nespustí.

## T14: batéria

Výsledok je na konci obrazovky. Je to spotreba celého telefónu, nielen appky, preto:

- **Záznam:** aspoň hodina prechádzky so zhasnutým displejom, telefón nenabíjajte ani nepoužívajte. Limit je 5 % za hodinu.
- **Pokoj:** aspoň 12 hodín bez nabíjania, napríklad v noci. Na porovnanie spravte rovnakú noc s vypnutým sledovaním. Rozdiel smie byť najviac 2 % za deň.

## Odovzdanie výsledkov

Ikona zdieľania vpravo hore vytvorí `befitting-trasy.zip` s trasami a denníkom udalostí. Obsahuje vašu polohu, uložte ho preto do priečinka `secret/`. Ten sa do gitu nedostane.

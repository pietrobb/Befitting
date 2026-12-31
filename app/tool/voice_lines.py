"""Preklady hlášok komentátorov: assets/voice_lines/<jazyk>.json (slovenský text -> preklad).

python voice_lines.py status              koľko hlášok má ktorý jazyk
python voice_lines.py list <postava>      očíslované hlášky na preklad: číslo|situácia|slovensky|anglicky
python voice_lines.py save <jazyk> <súbor> riadky „číslo|preklad“ skontroluje a uloží
"""

import json
import pathlib
import re
import sys

APP = pathlib.Path(__file__).resolve().parent.parent
OUT = APP / 'assets/voice_lines'
PEOPLE = ['komornik', 'hrdina', 'krcmar', 'kazatel']


def read(path):
    return json.loads(path.read_text(encoding='utf-8'))


def source():
    """(postava, situácia, slovensky, anglicky) bez hlášok, ktoré sú už v assets/i18n."""
    done, seen, out = read(APP / 'assets/i18n/en.json'), set(), []
    for who in PEOPLE:
        for line in read(APP / f'assets/voices/{who}.json')['lines']:
            for sk, en in ((line['sk'], line['en']), (line.get('sk_clean'), line.get('en_clean'))):
                if sk and sk not in done and sk not in seen:
                    seen.add(sk)
                    out.append((who, line['situation'], sk, en))
    return out


def slots(text):
    return sorted(re.findall(r'\{\w+\}', text))


def save(language, path):
    texts, bad = read(OUT / f'{language}.json'), []
    lines = source()
    for row in pathlib.Path(path).read_text(encoding='utf-8').splitlines():
        if not row.strip():
            continue
        number, _, text = row.partition('|')
        sk = lines[int(number) - 1][2]
        text = text.strip()
        if not text or '|' in text or slots(text) != slots(sk):
            bad.append(row)
        else:
            texts[sk] = text
    ordered = {l[2]: texts[l[2]] for l in lines if l[2] in texts}
    (OUT / f'{language}.json').write_text(
        json.dumps(ordered, ensure_ascii=False, indent=1) + '\n', encoding='utf-8', newline='\n')
    missing = [i for i, l in enumerate(lines, 1) if l[2] not in ordered]
    same = len(ordered) - len(set(ordered.values()))
    print(f'{language}: {len(ordered)}/{len(lines)}, rovnaké preklady: {same}, chybné riadky: {bad}, chýba: {missing[:40]}')


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    match sys.argv[1:]:
        case ['status']:
            total = len(source())
            for f in sorted(OUT.glob('*.json')):
                print(f'{f.stem}: {len(read(f))}/{total}')
        case ['list', who]:
            for i, (p, situation, sk, en) in enumerate(source(), 1):
                if p == who:
                    print(f'{i}|{situation}|{sk}|{en}')
        case ['save', language, path]:
            save(language, path)
        case _:
            sys.exit(__doc__)

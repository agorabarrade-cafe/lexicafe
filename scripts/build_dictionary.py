#!/usr/bin/env python3
"""Genera el léxico jugable a partir del diccionario morfológico español."""
import argparse
import re
import unicodedata
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FREELING_REVISION = '0bae6b7f6d1b405e67658895de54b59bfb3b6338'
SOURCE = (
    'https://raw.githubusercontent.com/TALP-UPC/FreeLing/'
    f'{FREELING_REVISION}/data/es/dictionary/entries'
)
SOURCE_FILES = ('MM.adj', 'MM.adv', 'MM.int', 'MM.nom', 'MM.tanc', 'MM.vaux', 'MM.verb')
DICTIONARY_DIR = ROOT / 'priv/dictionary'
DEFAULT_OUTPUT = DICTIONARY_DIR / 'es_lexicafe_spanish.txt'
BASE = DICTIONARY_DIR / 'es_mx_demo.txt'
COFFEE = DICTIONARY_DIR / 'es_cafe_especialidad.txt'
ACCENT_FOLD = str.maketrans('ÁÉÍÓÚÜ', 'AEIOUU')
# FreeLing also includes some unadapted English borrowings as common nouns.
UNADAPTED_ENGLISH = {
    'BATCH', 'CAR', 'CITY', 'HARDWARE', 'LOOK', 'MARKETING', 'MY',
    'ONLINE', 'SOFTWARE', 'WATER',
}
SPANISH_FORM = re.compile(r'[a-záéíóúüñ]{2,11}')
LEXICAL_TAG = re.compile(r'(?:NC[A-Z0-9]+|[ACDIPRSVZ][A-Z0-9]*)')


def playable(word):
    word = unicodedata.normalize('NFC', word)
    if SPANISH_FORM.fullmatch(word):
        return word.upper().translate(ACCENT_FOLD)
    return None


def spanish_words(lines):
    for line in lines:
        fields = line.split()
        # FreeLing records a surface form, followed by lemma and tag pairs.
        if len(fields) < 3 or len(fields) % 2 == 0:
            continue
        if any(LEXICAL_TAG.fullmatch(tag) for tag in fields[2::2]):
            word = playable(fields[0])
            if word:
                yield word


def source_lines(source_files):
    if source_files:
        for path in source_files:
            with path.open(encoding='utf-8-sig') as source:
                yield from source
    else:
        for name in SOURCE_FILES:
            with urllib.request.urlopen(f'{SOURCE}/{name}', timeout=60) as source:
                for line in source:
                    yield line.decode('utf-8')


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        '--source-file', type=Path, action='append',
        help='Archivo de entradas de FreeLing guardado localmente. Se puede repetir.',
    )
    parser.add_argument('--output', type=Path, default=DEFAULT_OUTPUT)
    args = parser.parse_args()

    try:
        words = set(spanish_words(source_lines(args.source_file)))
    except (OSError, UnicodeError) as exc:
        raise SystemExit(f'Error al leer las entradas españolas de FreeLing: {exc}') from exc

    if len(words) < 10000:
        raise SystemExit('La fuente debe contener al menos 10,000 formas españolas jugables.')

    for path in (BASE, COFFEE):
        with path.open(encoding='utf-8') as source:
            for line in source:
                if not line.lstrip().startswith('#'):
                    words.update(word for token in line.split() if (word := playable(token.lower())))

    words.difference_update(UNADAPTED_ENGLISH)

    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(''.join(f'{word}\n' for word in sorted(words)), encoding='utf-8')
    print(f'Lexicafé: {len(words):,} palabras incorporadas a {args.output}')


if __name__ == '__main__':
    main()

#!/usr/bin/env python3
"""Regenerate applet/po/wayclip@woc.is.pot and update the .po files.

Strings come from the JS and Python sources (xgettext, keyword _) and from
settings-schema.json / metadata.json, which xlet-settings and Cinnamon
translate with the applet's domain.

    tools/makepot.py
"""
import json
import os
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
APPLET = os.path.join(ROOT, 'applet')
UUID = json.load(open(os.path.join(APPLET, 'metadata.json')))['uuid']
PO_DIR = os.path.join(APPLET, 'po')
POT = os.path.join(PO_DIR, UUID + '.pot')


def po_escape(s):
    return s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n')


def json_strings():
    out = []  # (msgid, reference)
    schema = json.load(open(os.path.join(APPLET, 'settings-schema.json')))
    for key, item in schema.items():
        ref = f'settings-schema.json:{key}'
        for field in ('description', 'tooltip', 'units'):
            if isinstance(item.get(field), str) and item[field].strip():
                out.append((item[field], f'{ref}->{field}'))
        for option in (item.get('options') or {}):
            out.append((option, f'{ref}->options'))
        for column in (item.get('columns') or []):
            if column.get('title'):
                out.append((column['title'], f'{ref}->columns'))
    meta = json.load(open(os.path.join(APPLET, 'metadata.json')))
    for field in ('name', 'description', 'comments'):
        if meta.get(field):
            out.append((meta[field], f'metadata.json->{field}'))
    return out


def main():
    os.makedirs(PO_DIR, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        code_pot = os.path.join(tmp, 'code.pot')
        js = sorted(f for f in os.listdir(APPLET) if f.endswith('.js'))
        py = sorted(f for f in os.listdir(APPLET) if f.endswith('.py'))
        subprocess.run(['xgettext', '--from-code=UTF-8', '--language=JavaScript', '--keyword=_',
                        '--add-comments=TRANSLATORS', '-o', code_pot] + js, cwd=APPLET, check=True)
        subprocess.run(['xgettext', '--from-code=UTF-8', '--language=Python', '--keyword=_', '-j',
                        '-o', code_pot] + py, cwd=APPLET, check=True)

        json_pot = os.path.join(tmp, 'json.pot')
        seen = {}
        for msgid, ref in json_strings():
            seen.setdefault(msgid, []).append(ref)
        with open(json_pot, 'w') as f:
            f.write('msgid ""\nmsgstr ""\n"Content-Type: text/plain; charset=UTF-8\\n"\n\n')
            for msgid, refs in seen.items():
                f.write(''.join(f'#. {r}\n' for r in refs))
                f.write(f'msgid "{po_escape(msgid)}"\nmsgstr ""\n\n')

        subprocess.run(['msgcat', '--use-first', '-o', POT, code_pot, json_pot], check=True)

    # Header the way Cinnamon spices expect it.
    pot = open(POT).read().replace('Project-Id-Version: PACKAGE VERSION',
                                   f'Project-Id-Version: {UUID}')
    open(POT, 'w').write(pot)

    for po in sorted(f for f in os.listdir(PO_DIR) if f.endswith('.po')):
        subprocess.run(['msgmerge', '--quiet', '--update', '--backup=none',
                        os.path.join(PO_DIR, po), POT], check=True)
        print('updated', po)
    print('wrote', os.path.relpath(POT, ROOT))


if __name__ == '__main__':
    sys.exit(main())

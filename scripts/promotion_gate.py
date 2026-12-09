"""Validate staging evidence and locate the acceptance decision before prod approval."""
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
from datetime import datetime, timedelta, timezone

from release_metadata import published_release


def github(*args):
    return json.loads(subprocess.check_output(['gh', 'api', *args], text=True, timeout=30))


def require_recent(timestamp):
    approved = datetime.fromisoformat(timestamp.replace('Z', '+00:00'))
    if approved.tzinfo is None or not timedelta(0) <= datetime.now(timezone.utc) - approved <= timedelta(hours=24):
        raise ValueError('Staging evidence or acceptance approval is older than 24 hours')


def main():
    tag = os.environ['TAG']
    published_release(tag)
    rollback = os.environ.get('ROLLBACK') == 'true'
    target = 'prod' if rollback else 'staging'
    run_id = os.environ['EVIDENCE_RUN']
    if not re.fullmatch(r'[1-9][0-9]*', run_id):
        raise ValueError('Supply the workflow run ID')
    repo = os.environ['GITHUB_REPOSITORY']
    run = github(f'repos/{repo}/actions/runs/{run_id}')
    if run['conclusion'] != 'success' or run['path'].split('@')[0] not in {
            '.github/workflows/release.yml', '.github/workflows/deploy.yml'}:
        raise ValueError('Expected a successful release or deployment workflow')
    if run['event'] == 'workflow_dispatch' and run['head_branch'] != 'main':
        raise ValueError('Manual evidence must come from main')
    artifact = f"{target}-receipt-{run_id}-{run['run_attempt']}"
    subprocess.run(['gh', 'run', 'download', run_id, '--name', artifact, '--dir', 'staging-evidence'],
                   check=True, timeout=60)
    receipt = json.loads(Path('staging-evidence/receipt.json').read_text())
    if receipt['tag'] != tag or receipt['environment'] != target:
        raise ValueError('Receipt belongs to another release or target')
    manifest_hash = hashlib.sha256(Path('release-assets/deployment.json').read_bytes()).hexdigest()
    if receipt['manifest_sha256'] != manifest_hash:
        raise ValueError('Release assets differ from the verified deployment')
    if rollback:
        with Path(os.environ['GITHUB_STEP_SUMMARY']).open('a', encoding='utf-8') as summary:
            summary.write(f'Rollback auf {tag}. [Früherer Prod-Lauf]({run["html_url"]})\n')
        return
    solo_reviewer = os.environ.get('SOLO_REVIEWER')
    if solo_reviewer:
        require_recent(run['updated_at'])
        with Path(os.environ['GITHUB_STEP_SUMMARY']).open('a', encoding='utf-8') as summary:
            summary.write(f'## Prod-Freigabe für {tag} in Einzelarbeit\n\n'
                          f'[Staging-Prüfbericht]({run["html_url"]})\n\n'
                          f'Manifest SHA-256 `{manifest_hash}`\n\n'
                          f'{solo_reviewer} prüft die Ergebnisse und bestätigt die Freigabe in GitHub.\n')
        return
    acceptance = Path('docs/abnahme', tag + '.md')
    notes = acceptance.read_text(encoding='utf-8')
    time_field = re.search(r'^Freigabezeit \(UTC\): (.+)$', notes, re.M)
    if ('Entscheid: freigegeben' not in notes.splitlines()
            or f'Staging-Lauf: {run_id}' not in notes.splitlines()
            or f'Manifest-SHA256: {manifest_hash}' not in notes.splitlines()
            or time_field is None):
        raise ValueError('The acceptance record must approve the exact staging run and manifest')
    require_recent(time_field[1])
    revision = subprocess.check_output(['git', 'rev-parse', 'HEAD'], text=True).strip()
    with Path(os.environ['GITHUB_STEP_SUMMARY']).open('a', encoding='utf-8') as summary:
        summary.write(f'## Prod-Freigabe für {tag}\n\n'
                      f'[Abnahmeprotokoll](https://github.com/{repo}/blob/{revision}/{acceptance.as_posix()})\n\n'
                      f'[Staging-Nachweis]({run["html_url"]})\n\nManifest SHA-256 `{manifest_hash}`\n')


if __name__ == '__main__':
    main()

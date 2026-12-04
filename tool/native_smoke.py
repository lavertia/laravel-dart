#!/usr/bin/env python3
"""Run from the starter root after building frontend and native artisan."""
import json
import os
from pathlib import Path
import signal
import subprocess
import tempfile
import time
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
BINARY = ROOT / 'build/artisan/bundle/bin/artisan'

def get(url, headers=None):
    with urllib.request.urlopen(urllib.request.Request(url, headers=headers or {}), timeout=5) as response:
        return response.status, response.read(), response.headers

with tempfile.TemporaryDirectory(prefix='laravel-dart-smoke-') as folder:
    env = {**os.environ, 'APP_ENV': 'testing', 'HOST': '127.0.0.1', 'PORT': '18088',
           'METRICS_PORT': '18089', 'HTTP_WORKERS': '2', 'DB_CONNECTION': 'sqlite',
           'DB_SQLITE_PATH': str(Path(folder)/'test.sqlite'), 'CACHE_STORE': 'memory',
           'QUEUE_CONNECTION': 'database', 'MAIL_MAILER': 'disabled',
           'STORAGE_DRIVER': 'local', 'STORAGE_PRIVATE_PATH': str(Path(folder)/'private'),
           'INERTIA_DEMO': 'true'}
    env.pop('METRICS_TOKEN', None)
    for arguments in [['migrate'], ['migrate:status'], ['storage:probe'], ['cache:probe']]:
        subprocess.run([str(BINARY), *arguments], cwd=ROOT, env=env, check=True, timeout=30)
    process = subprocess.Popen([str(BINARY), 'serve'], cwd=ROOT, env=env)
    try:
        for _ in range(100):
            if process.poll() is not None:
                raise RuntimeError('Native application exited before readiness.')
            try:
                if get('http://127.0.0.1:18089/ready')[0] == 200:
                    break
            except OSError:
                pass
            time.sleep(.1)
        else:
            raise RuntimeError('Native readiness timed out.')
        for _ in range(20):
            status, data, headers = get('http://127.0.0.1:18088/up')
            assert status == 200 and json.loads(data)['status'] == 'ok'
            assert len(headers['x-request-id']) == 32
        status, data, _ = get('http://127.0.0.1:18088/inertia', {'X-Inertia': 'true'})
        assert status == 200 and json.loads(data)['component'] == 'Home'
        assert get('http://127.0.0.1:18088/assets/app.js')[1] == (ROOT/'public/assets/app.js').read_bytes()
        assert get('http://127.0.0.1:18088/assets/app.css')[1] == (ROOT/'public/assets/app.css').read_bytes()
        metrics = get('http://127.0.0.1:18089/metrics')[1].decode()
        assert 'laravel_dart_workers_ready 2' in metrics
        process.send_signal(signal.SIGTERM)
        assert process.wait(timeout=35) == 0
    finally:
        if process.poll() is None:
            process.kill()
            process.wait(timeout=5)
    subprocess.run([str(BINARY), 'migrate:rollback', '--force'], cwd=ROOT, env=env, check=True, timeout=30)
print('Native SQLite, two-worker HTTP/Inertia/assets/metrics and SIGTERM smoke passed.')

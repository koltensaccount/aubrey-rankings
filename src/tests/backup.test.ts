import { it } from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { spawnSync } from 'node:child_process';

it('backup keeps the local copy and reports off-server success, failure and stalls', () => {
  for (const mode of ['ok', 'fail', 'stall', 'unconfigured', 'dump-failure']) {
    const root = mkdtempSync(join(tmpdir(), 'aubrey-backup-test-'));
    try {
      const bin = join(root, 'bin');
      const backups = join(root, 'backups');
      mkdirSync(bin);
      const command = (name: string, body: string) =>
        writeFileSync(join(bin, name), '#!/bin/bash\n' + body, { mode: 0o755 });
      command('docker', 'if [ "$1" = exec ]; then [ "$TEST_MODE" != dump-failure ] || exit 1; echo dump; else echo art | gzip; fi');
      command('logger', 'echo "$*" >> "$TEST_ROOT/syslog"');
      command('rclone', `if [ "$1" = listremotes ]; then [ "$TEST_MODE" = unconfigured ] || echo gdrive:; exit 0; fi
case "$TEST_MODE" in fail) exit 1;; stall) exec sleep 30;; esac`);
      const result = spawnSync('bash', [resolve('scripts/backup.sh')], {
        env: { ...process.env, PATH: bin + ':' + process.env.PATH, BACKUP_DIR: backups, TEST_ROOT: root, TEST_MODE: mode, OFFSITE_TIMEOUT: '1s' },
        encoding: 'utf8',
        timeout: 15000,
      });
      const output = result.stdout + result.stderr;
      if (mode === 'dump-failure') {
        assert.notEqual(result.status, 0, output);
        continue;
      }
      assert.equal(result.status, 0, output);
      assert.equal(readdirSync(backups).filter((name) => name.startsWith('aubrey_')).length, 2);
      assert.equal(existsSync(join(backups, '.last-offsite-success')), mode === 'ok');
      assert.equal(output.includes('completed successfully'), mode === 'ok');
      assert.equal(existsSync(join(root, 'syslog')), mode !== 'ok');
      if (mode === 'fail' || mode === 'stall') assert.match(readFileSync(join(root, 'syslog'), 'utf8'), /off-server copy: FAILED/);
    } finally {
      rmSync(root, { recursive: true, force: true });
    }
  }
});

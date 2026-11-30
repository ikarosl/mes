import { execFileSync, spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../', import.meta.url));
const readGit = (...args) => execFileSync('git', args, { cwd: root, encoding: 'utf8' }).trim();

const imageVersion = () => {
  const [commitSeconds, revision] = readGit('show', '-s', '--format=%ct%n%H', 'HEAD').split(
    /\r?\n/,
  );
  const isDirty = Boolean(readGit('status', '--porcelain=v1', '--untracked-files=normal'));
  const date = isDirty ? new Date() : new Date(Number(commitSeconds) * 1000);
  const timestamp = date
    .toISOString()
    .replace(/[-:]/g, '')
    .replace('T', '-')
    .replace(/\.\d{3}/, '');
  return `${timestamp}-${revision.slice(0, 8)}${isDirty ? '-dirty' : ''}`;
};

const main = (command) => {
  if (command === '--print-tag') {
    console.log(imageVersion());
    return;
  }
  if (command !== 'api' && command !== 'web') {
    throw new Error('Usage: node scripts/build-image.mjs <api|web|--print-tag>');
  }

  const namespace = process.env.DOCKER_HUB_USERNAME?.trim() || 'ikarosl';
  const repository = `${namespace}/easy-mes-${command}`;
  const versionedImage = `${repository}:${imageVersion()}`;
  const latestImage = `${repository}:latest`;
  const build = spawnSync(
    'docker',
    [
      'build',
      '-f',
      `infra/docker/${command}.Dockerfile`,
      '-t',
      versionedImage,
      '-t',
      latestImage,
      '.',
    ],
    { cwd: root, stdio: 'inherit' },
  );
  if (build.error) throw build.error;
  if (build.status !== 0) {
    process.exitCode = build.status ?? 1;
    return;
  }

  console.log(`Local image tags:\n${versionedImage}\n${latestImage}`);
};

try {
  main(process.argv[2]);
} catch (error) {
  console.error(error instanceof Error ? error.message : error);
  process.exitCode = 1;
}

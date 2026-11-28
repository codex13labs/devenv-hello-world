import { buildApp } from './app.js';
import { loadConfig } from './config/runtime.js';

const config = loadConfig();
const app = await buildApp({ config, logger: true });

let shuttingDown = false;

async function shutdown(signal: NodeJS.Signals): Promise<void> {
  if (shuttingDown) return;
  shuttingDown = true;

  app.log.info({ signal }, 'Graceful shutdown requested');

  try {
    await app.close();
    process.exitCode = 0;
  } catch (error: unknown) {
    app.log.error({ err: error }, 'Graceful shutdown failed');
    process.exitCode = 1;
  }
}

process.once('SIGINT', () => void shutdown('SIGINT'));
process.once('SIGTERM', () => void shutdown('SIGTERM'));

try {
  await app.listen({ host: config.host, port: config.port });
  app.log.info({ host: config.host, port: config.port }, 'Application is listening');
} catch (error: unknown) {
  app.log.error({ err: error }, 'Application startup failed');
  process.exitCode = 1;
  await app.close();
}

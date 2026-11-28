import type { DatabaseService, ReadinessResult } from '../../src/database/service.js';

export class FakeDatabase implements DatabaseService {
  public counter = 0;
  public readiness: ReadinessResult = { ready: true };
  public failReads = false;
  public failWrites = false;
  public initialized = false;
  public closed = false;

  public initialize(): Promise<void> {
    this.initialized = true;
    return Promise.resolve();
  }

  public checkReadiness(): Promise<ReadinessResult> {
    return Promise.resolve(this.readiness);
  }

  public getCounter(): Promise<number> {
    return this.failReads
      ? Promise.reject(new Error('controlled read failure'))
      : Promise.resolve(this.counter);
  }

  public incrementCounter(): Promise<number> {
    if (this.failWrites) return Promise.reject(new Error('controlled write failure'));
    this.counter += 1;
    return Promise.resolve(this.counter);
  }

  public verifyTransactionalWrite(): Promise<boolean> {
    return Promise.resolve(true);
  }

  public close(): Promise<void> {
    this.closed = true;
    return Promise.resolve();
  }
}

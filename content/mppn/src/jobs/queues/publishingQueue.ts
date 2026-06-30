import { Queue } from 'bullmq';
import { config } from '../../config';
import IORedis from 'ioredis';

const connection = new IORedis(config.redisUrl);

export const publishingQueue = new Queue('publishing', {
  connection,
  defaultJobOptions: {
    attempts: 3,
    backoff: {
      type: 'exponential',
      delay: 1000,
    },
  },
});

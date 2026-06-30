import { Queue } from 'bullmq';
import { config } from '../../config';
import IORedis from 'ioredis';

const connection = new IORedis(config.redisUrl);

export const notionQueue = new Queue('notion-polling', {
  connection,
  defaultJobOptions: {
    attempts: 1,
    repeat: {
      every: 60000 * 5, // Every 5 minutes
    },
  },
});

// Add the repeatable job
export const startNotionPolling = async () => {
  await notionQueue.add('poll-notion', {}, {
    repeat: {
      every: 60000 * 5,
    },
  });
};

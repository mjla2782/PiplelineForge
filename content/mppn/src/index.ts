import Fastify from 'fastify';
import { config } from './config';
import { publishingQueue } from './jobs/queues/publishingQueue';
import './jobs/workers/publishingWorker'; // Start the worker
import './jobs/workers/notionWorker'; // Start the Notion worker
import { startNotionPolling } from './jobs/queues/notionQueue';
import { query } from './db';
import { webhookRoutes } from './api/routes/webhooks';

const fastify = Fastify({
  logger: true,
});

// Register routes
fastify.register(webhookRoutes, { prefix: '/webhooks' });

// Health check
fastify.get('/health', async (request, reply) => {
  try {
    // Check DB
    await query('SELECT 1');
    return { status: 'ok', database: 'connected' };
  } catch (error) {
    fastify.log.error(error);
    reply.status(500).send({ status: 'error', database: 'disconnected' });
  }
});

// Create content (sample endpoint)
fastify.post('/content', async (request, reply) => {
  const { title, bodyMarkdown, slug, platforms } = request.body as any;
  
  try {
    const result = await query(
      'INSERT INTO content (title, body_markdown, slug, status) VALUES ($1, $2, $3, $4) RETURNING id',
      [title, bodyMarkdown, slug, 'draft']
    );
    
    const contentId = result.rows[0].id;
    
    // If platforms are provided, schedule them
    if (platforms && Array.isArray(platforms)) {
      for (const platform of platforms) {
        // 1. Insert into content_platforms
        await query(
          'INSERT INTO content_platforms (content_id, platform_name, platform_status) VALUES ($1, $2, $3)',
          [contentId, platform, 'pending']
        );

        // 2. Add to queue
        await publishingQueue.add(`publish-${platform}`, {
          contentId,
          platform,
        });
      }
    }
    
    return { contentId, status: 'created' };
  } catch (error) {
    fastify.log.error(error);
    reply.status(500).send({ error: 'Failed to create content' });
  }
});

const start = async () => {
  try {
    await fastify.listen({ port: config.port, host: '0.0.0.0' });
    console.log(`Server is running on http://0.0.0.0:${config.port}`);
    
    // Start Notion Polling
    if (config.notion.apiKey && config.notion.databaseId) {
      await startNotionPolling();
      console.log('Notion polling started');
    }
  } catch (err) {
    fastify.log.error(err);
    process.exit(1);
  }
};

start();

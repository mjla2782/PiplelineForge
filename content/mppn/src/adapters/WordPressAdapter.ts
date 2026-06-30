import axios from 'axios';
import { marked } from 'marked';
import { PlatformAdapter, ContentData, PublishingResult } from './types';

export interface WordPressConfig {
  apiUrl: string;
  username: string;
  applicationPassword: string;
}

export class WordPressAdapter implements PlatformAdapter {
  constructor(private config: WordPressConfig) {}

  async publish(content: ContentData): Promise<PublishingResult> {
    try {
      const auth = Buffer.from(`${this.config.username}:${this.config.applicationPassword}`).toString('base64');
      const htmlContent = marked.parse(content.bodyMarkdown);
      
      const response = await axios.post(
        `${this.config.apiUrl}/wp-json/wp/v2/posts`,
        {
          title: content.title,
          content: htmlContent,
          status: 'publish',
          slug: content.slug,
        },
        {
          headers: {
            Authorization: `Basic ${auth}`,
          },
        }
      );

      return {
        success: true,
        externalId: response.data.id.toString(),
      };
    } catch (error: any) {
      console.error('WordPress publishing failed:', error.response?.data || error.message);
      return {
        success: false,
        error: error.response?.data?.message || error.message,
      };
    }
  }
}

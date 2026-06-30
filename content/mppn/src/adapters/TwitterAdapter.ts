import axios from 'axios';
import { PlatformAdapter, ContentData, PublishingResult } from './types';

export interface TwitterConfig {
  accessToken: string;
}

export class TwitterAdapter implements PlatformAdapter {
  constructor(private config: TwitterConfig) {}

  async publish(content: ContentData): Promise<PublishingResult> {
    try {
      // Using X (Twitter) API v2 /2/tweets
      const response = await axios.post(
        'https://api.twitter.com/2/tweets',
        {
          text: `${content.title}\n\n${content.bodyMarkdown}`,
        },
        {
          headers: {
            Authorization: `Bearer ${this.config.accessToken}`,
            'Content-Type': 'application/json',
          },
        }
      );

      return {
        success: true,
        externalId: response.data.data.id,
      };
    } catch (error: any) {
      console.error('Twitter publishing failed:', error.response?.data || error.message);
      return {
        success: false,
        error: error.response?.data?.detail || error.message,
      };
    }
  }
}

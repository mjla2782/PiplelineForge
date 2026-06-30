import axios from 'axios';
import { PlatformAdapter, ContentData, PublishingResult } from './types';

export interface ButtondownConfig {
  apiKey: string;
}

export class ButtondownAdapter implements PlatformAdapter {
  constructor(private config: ButtondownConfig) {}

  async publish(content: ContentData): Promise<PublishingResult> {
    try {
      const response = await axios.post(
        'https://api.buttondown.email/v1/emails',
        {
          body: content.bodyMarkdown,
          subject: content.title,
        },
        {
          headers: {
            Authorization: `Token ${this.config.apiKey}`,
          },
        }
      );

      return {
        success: true,
        externalId: response.data.id,
      };
    } catch (error: any) {
      console.error('Buttondown publishing failed:', error.response?.data || error.message);
      return {
        success: false,
        error: error.response?.data?.detail || error.message,
      };
    }
  }
}

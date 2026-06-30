export interface PublishingResult {
  success: boolean;
  externalId?: string;
  error?: string;
}

export interface ContentData {
  title: string;
  bodyMarkdown: string;
  slug: string;
  metadata?: any;
}

export interface PlatformAdapter {
  publish(content: ContentData): Promise<PublishingResult>;
}

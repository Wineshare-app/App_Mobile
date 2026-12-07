export interface Article {
  title: string;
  tags?: string[];
  category: string;
  excerpt: string;
  body: string;
  image?: string;
  author: string;
  authorImage?: string;
  readingMinutes?: number;
  publishedAt?: Date;
}

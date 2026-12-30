export interface ContentBlock {
  kind: string;
  text?: string;
  url?: string;
}

const SCRIPT_STYLE: RegExp = /<(script|style)[^>]*>[\s\S]*?<\/\1>/gi;
const IMG_TAG: RegExp = /<img\b[^>]*>/gi;
const SRC_ATTR: RegExp = /src\s*=\s*["']([^"']+)["']/i;
const TAG: RegExp = /<[^>]+>/g;

export class HtmlBlocks {
  static parse(html: string, baseUrl: string): ContentBlock[] {
    const blocks: ContentBlock[] = [];
    const cleaned: string = html.replace(SCRIPT_STYLE, '');
    let lastIndex: number = 0;
    IMG_TAG.lastIndex = 0;
    let match: RegExpExecArray | null = IMG_TAG.exec(cleaned);
    while (match !== null) {
      const start: number = match.index;
      if (start > lastIndex) {
        HtmlBlocks.appendText(blocks, cleaned.substring(lastIndex, start));
      }
      const srcMatch: RegExpExecArray | null = SRC_ATTR.exec(match[0]);
      if (srcMatch !== null && srcMatch[1].length > 0) {
        const block: ContentBlock = {
          kind: 'image',
          url: HtmlBlocks.resolveUrl(baseUrl, srcMatch[1].trim()),
        };
        blocks.push(block);
      }
      lastIndex = match.index + match[0].length;
      match = IMG_TAG.exec(cleaned);
    }
    if (lastIndex < cleaned.length) {
      HtmlBlocks.appendText(blocks, cleaned.substring(lastIndex));
    }
    return blocks;
  }

  private static appendText(blocks: ContentBlock[], fragment: string): void {
    if (fragment.trim().length === 0) {
      return;
    }
    const withBreaks: string = fragment
      .replace(/<br\s*\/?>/gi, '\n')
      .replace(/<\/(p|div|li|h[1-6]|blockquote|tr|pre|section|article)>/gi, '\n')
      .replace(/<(p|div|li|h[1-6]|blockquote|tr|pre|section|article)\b[^>]*>/gi, '\n')
      .replace(TAG, '');
    const decoded: string = HtmlBlocks.decodeEntities(withBreaks);
    const paragraphs: string[] = decoded.split(/\n+/);
    for (const raw of paragraphs) {
      const text: string = raw.replace(/[ \t\r]+/g, ' ').trim();
      if (text.length > 0) {
        const block: ContentBlock = { kind: 'text', text: text };
        blocks.push(block);
      }
    }
  }

  private static decodeEntities(text: string): string {
    return text
      .replace(/&nbsp;/g, ' ')
      .replace(/&lt;/g, '<')
      .replace(/&gt;/g, '>')
      .replace(/&quot;/g, '"')
      .replace(/&#39;/g, '\'')
      .replace(/&amp;/g, '&');
  }

  private static resolveUrl(baseUrl: string, raw: string): string {
    if (raw.startsWith('http://') || raw.startsWith('https://') || raw.startsWith('data:')) {
      return raw;
    }
    if (raw.startsWith('//')) {
      return 'https:' + raw;
    }
    if (baseUrl.length === 0) {
      return raw;
    }
    if (raw.startsWith('/')) {
      const originMatch: RegExpMatchArray | null = baseUrl.match(/^https?:\/\/[^/]+/);
      if (originMatch !== null) {
        return originMatch[0] + raw;
      }
      return raw;
    }
    return baseUrl.replace(/\/[^/]*$/, '/') + raw;
  }
}

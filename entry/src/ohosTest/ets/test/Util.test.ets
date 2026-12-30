import { describe, it, expect } from '@ohos/hypium';
import { HtmlBlocks, ContentBlock } from '../../../main/ets/common/HtmlBlocks';
import { TimeFormat } from '../../../main/ets/common/TimeFormat';

export default function utilTest() {
  describe('UtilTest', () => {
    it('htmlBlocksParsesTextAndAbsoluteImage', 0, () => {
      const blocks: ContentBlock[] = HtmlBlocks.parse(
        '<p>Hello <b>world</b></p><img src="https://example.com/a.png" alt="x">',
        'https://example.com/feed.xml',
      );
      expect(blocks.length).assertEqual(2);
      expect(blocks[0].kind).assertEqual('text');
      expect(blocks[0].text).assertEqual('Hello world');
      expect(blocks[1].kind).assertEqual('image');
      expect(blocks[1].url).assertEqual('https://example.com/a.png');
    });

    it('htmlBlocksResolvesRelativeImage', 0, () => {
      const blocks: ContentBlock[] = HtmlBlocks.parse('<img src="/img/pic.png">', 'https://blog.example.com/posts/1');
      expect(blocks.length).assertEqual(1);
      expect(blocks[0].url).assertEqual('https://blog.example.com/img/pic.png');
    });

    it('htmlBlocksStripsScriptAndStyle', 0, () => {
      const blocks: ContentBlock[] = HtmlBlocks.parse(
        '<style>body{color:red}</style><script>alert(1)</script><p>safe text</p>',
        '',
      );
      expect(blocks.length).assertEqual(1);
      expect(blocks[0].text).assertEqual('safe text');
    });

    it('htmlBlocksDecodesEntitiesAndSplitsParagraphs', 0, () => {
      const blocks: ContentBlock[] = HtmlBlocks.parse('<p>a &amp; b</p><p>c &lt; d</p>', '');
      expect(blocks.length).assertEqual(2);
      expect(blocks[0].text).assertEqual('a & b');
      expect(blocks[1].text).assertEqual('c < d');
    });

    it('timeFormatRelativeRecent', 0, () => {
      const tenMinutesAgo: string = new Date(Date.now() - 10 * 60 * 1000).toISOString();
      expect(TimeFormat.relative(tenMinutesAgo)).assertContain('分钟前');
      const twoHoursAgo: string = new Date(Date.now() - 2 * 3600 * 1000).toISOString();
      expect(TimeFormat.relative(twoHoursAgo)).assertContain('小时前');
    });

    it('timeFormatAbsoluteFallback', 0, () => {
      expect(TimeFormat.absolute('not-a-date')).assertEqual('not-a-date');
    });
  });
}

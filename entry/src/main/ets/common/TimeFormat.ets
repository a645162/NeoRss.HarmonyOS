export class TimeFormat {
  static relative(raw?: string | null): string {
    if (!raw || raw.length === 0) {
      return '';
    }
    const time: number = Date.parse(raw);
    if (isNaN(time)) {
      return raw;
    }
    const diffMinutes: number = Math.floor((Date.now() - time) / 60000);
    if (diffMinutes < 1) {
      return '刚刚';
    }
    if (diffMinutes < 60) {
      return `${diffMinutes} 分钟前`;
    }
    if (diffMinutes < 60 * 24) {
      return `${Math.floor(diffMinutes / 60)} 小时前`;
    }
    if (diffMinutes < 60 * 24 * 7) {
      return `${Math.floor(diffMinutes / (60 * 24))} 天前`;
    }
    return TimeFormat.absolute(raw);
  }

  static absolute(raw?: string | null): string {
    if (!raw || raw.length === 0) {
      return '';
    }
    const date: Date = new Date(raw);
    if (isNaN(date.getTime())) {
      return raw;
    }
    const pad = (n: number): string => n < 10 ? `0${n}` : `${n}`;
    return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())} ${pad(date.getHours())}:${pad(date.getMinutes())}`;
  }
}

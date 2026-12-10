import { ApiError } from '../../core/models/api-error';

const ranks: Readonly<Record<string, string>> = {
  Bronze: 'Bronz',
  Silver: 'Gümüş',
  Gold: 'Altın',
  Platinum: 'Platin',
  Diamond: 'Elmas',
  Master: 'Usta',
  Grandmaster: 'Büyükusta',
  Legend: 'Efsane',
};

export function rankLabel(rank: string): string {
  return Object.hasOwn(ranks, rank) ? ranks[rank] : rank;
}

export function rankClass(rank: string): string {
  return Object.hasOwn(ranks, rank)
    ? rank.toLowerCase()
    : 'default';
}

export function formatNumber(value: number, locale = 'tr-TR'): string {
  return new Intl.NumberFormat(locale, {
    maximumFractionDigits: 1,
  }).format(value);
}

export function formatDuration(
  seconds: number,
  locale = 'tr-TR',
): string {
  if (!Number.isFinite(seconds) || seconds < 0) {
    return '—';
  }

  const rounded = Math.round(seconds * 10) / 10;
  const minutes = Math.floor(rounded / 60);
  const remainder = rounded - minutes * 60;

  const minuteFormat = new Intl.NumberFormat(locale, {
    style: 'unit',
    unit: 'minute',
    unitDisplay: 'short',
    maximumFractionDigits: 0,
  });

  const secondFormat = new Intl.NumberFormat(locale, {
    style: 'unit',
    unit: 'second',
    unitDisplay: 'short',
    maximumFractionDigits: 1,
  });

  return minutes > 0
    ? `${minuteFormat.format(minutes)} ${secondFormat.format(remainder)}`
    : secondFormat.format(remainder);
}

export function formatProfileDate(value: string, locale = 'tr-TR'): string {
  const date = new Date(value);

  if (!Number.isFinite(date.getTime())) {
    return '—';
  }

  return new Intl.DateTimeFormat(locale, {
    day: 'numeric',
    month: 'long',
    year: 'numeric',
    timeZone: 'UTC',
  }).format(date);
}

export function profileErrorMessage(
  error: ApiError | null,
): string {
  if (!error) {
    return '';
  }

  if (error.status === 429) {
    return 'Çok fazla istek gönderildi. Biraz sonra tekrar deneyin.';
  }

  switch (error.kind) {
    case 'connection':
      return 'Sunucuya bağlanılamadı.';
    case 'timeout':
      return 'İstek zaman aşımına uğradı.';
    case 'authentication':
      return 'Oturumunuz doğrulanamadı.';
    case 'invalidResponse':
      return 'Sunucudan geçersiz profil verisi alındı.';
    default:
      return 'Profil verileri yüklenemedi.';
  }
}
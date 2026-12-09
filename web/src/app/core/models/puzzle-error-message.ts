import { ApiError } from './api-error';

export function puzzleErrorMessage(
  error: ApiError | null,
): string {
  if (!error) {
    return '';
  }

  switch (error.errorCode) {
    case 'SESSION_NOT_FOUND':
      return 'Oyun oturumu bulunamadı. Bulmacayı yeniden yükleyin.';

    case 'SESSION_VERSION_CONFLICT':
      return 'Oyun durumu değişti. Oturum yeniden eşitlenmeli.';

    case 'OPERATION_FINGERPRINT_CONFLICT':
      return 'Oyun işlemi çakıştı. Oturum yeniden eşitlenmeli.';

    case 'SESSION_OPERATION_LIMIT':
      return 'Oturum işlem sınırına ulaşıldı.';

    case 'GAME_SESSION_UNAVAILABLE':
      return 'Oyun servisi geçici olarak kullanılamıyor.';

    case 'RATE_LIMIT_EXCEEDED':
      return 'Çok fazla istek gönderdiniz. Biraz bekleyin.';

    case 'AUTH_SESSION_CHANGED':
    case 'AUTH_SESSION_EXPIRED':
      return 'Kullanıcı oturumu değişti. Bulmacayı yeniden açın.';

    case 'INVALID_PUZZLE_RESPONSE':
      return 'Sunucudan geçersiz oyun verisi alındı.';
  }

  if (error.status === 429) {
    return 'Çok fazla istek gönderdiniz. Biraz bekleyin.';
  }

  if (error.kind === 'connection') {
    return 'Sunucuya bağlanılamadı. İnternet bağlantınızı kontrol edin.';
  }

  if (error.kind === 'timeout') {
    return 'İstek zaman aşımına uğradı. Tekrar deneyin.';
  }

  if (error.status === 404) {
    return 'Bulmaca veya oyun oturumu bulunamadı.';
  }

  if (error.status === 403) {
    return 'Bu oyun işlemini gerçekleştirme yetkiniz yok.';
  }

  return 'Oyun işlemi tamamlanamadı. Lütfen tekrar deneyin.';
}

export function canRetryPuzzleOperation(
  error: ApiError,
): boolean {
  return (
    error.kind === 'connection' ||
    error.kind === 'timeout' ||
    error.kind === 'cancelled' ||
    error.kind === 'invalidResponse' ||
    error.status === 408 ||
    error.status === 429 ||
    (
      error.status !== null &&
      error.status >= 500
    )
  );
}
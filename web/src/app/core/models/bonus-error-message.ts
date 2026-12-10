import { ApiError } from './api-error';
import { puzzleErrorMessage } from './puzzle-error-message';

export function bonusErrorMessage(
  error: ApiError | null,
): string {
  if (!error) {
    return '';
  }

  switch (error.errorCode) {
    case 'BONUS_NOT_SOLVED':
      return 'Bonus bulmaca henüz tamamlanmadı.';

    case 'INVALID_BONUS_RESPONSE':
      return 'Bonus bulmaca bilgileri doğrulanamadı. Tekrar deneyin.';

    case 'AUTHENTICATION_REQUIRED':
      return 'Bonus bulmacaya erişmek için giriş yapmalısınız.';

    case 'SESSION_CONFLICT':
      return 'Bonus oturumu değişti. Güncel durumu tekrar yükleyin.';

    default:
      return puzzleErrorMessage(error) ?? 'Bir hata oluştu.';
  }
}
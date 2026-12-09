import { ApiError } from './api-error';

export function authErrorMessage(error: unknown): string {
  const failure = ApiError.fromUnknown(error);

  switch (failure.errorCode) {
    case 'AUTH_SESSION_CHANGED':
      return 'Oturum değişti. Lütfen tekrar deneyin.';

    case 'AUTH_SESSION_EXPIRED':
      return 'Oturumunuz sona erdi. Lütfen giriş yapın.';

    case 'AUTH_REFRESH_TEMPORARILY_UNAVAILABLE':
      return 'Oturum şu anda yenilenemiyor. Tekrar deneyin.';

    case 'INVALID_AUTH_RESPONSE':
    case 'INVALID_REGISTRATION_RESPONSE':
      return 'Sunucudan beklenmeyen bir yanıt alındı.';
  }

  switch (failure.kind) {
    case 'connection':
      return 'Sunucuya bağlanılamadı.';

    case 'timeout':
      return 'İstek zaman aşımına uğradı.';

    case 'invalidResponse':
      return 'Sunucudan geçersiz bir yanıt alındı.';
  }

  switch (failure.status) {
    case 400:
      return 'Lütfen girdiğiniz bilgileri kontrol edin.';

    case 401:
      return 'Giriş bilgilerinizi kontrol edin.';

    case 403:
      return 'Bu işlemi şu anda gerçekleştiremezsiniz.';

    case 409:
      return 'Girilen bilgiler mevcut bir kayıtla çakışıyor.';

    case 429:
      return 'Çok fazla istek gönderdiniz. Lütfen bekleyin.';

    case 500:
    case 502:
    case 503:
    case 504:
      return 'Sunucu şu anda hizmet veremiyor.';
  }

  return 'İşlem tamamlanamadı. Lütfen tekrar deneyin.';
}